import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

enum Tick { pending, failed, sent, delivered, read }

class Profile {
  Profile(this.id, this.username, this.displayName);

  factory Profile.fromRow(Map<String, dynamic> r) => Profile(
        r['id'] as String,
        r['username'] as String,
        r['display_name'] as String?,
      );

  final String id;
  final String username;
  final String? displayName;

  String get title =>
      (displayName ?? '').isNotEmpty ? displayName! : username;
}

class Msg {
  Msg({
    required this.id,
    required this.sender,
    required this.recipient,
    required this.body,
    required this.createdAt,
    this.deliveredAt,
    this.readAt,
    this.local,
  });

  factory Msg.fromRow(Map<String, dynamic> r) {
    DateTime? time(String k) =>
        r[k] == null ? null : DateTime.parse(r[k] as String).toLocal();
    return Msg(
      id: r['id'] as String,
      sender: r['sender'] as String,
      recipient: r['recipient'] as String,
      body: r['body'] as String,
      createdAt: time('created_at')!,
      deliveredAt: time('delivered_at'),
      readAt: time('read_at'),
    );
  }

  final String id, sender, recipient, body;
  final DateTime createdAt;
  final DateTime? deliveredAt, readAt;

  /// Hanya terisi untuk pesan yang belum sampai ke server (pending atau failed).
  final Tick? local;

  Tick get tick =>
      local ??
      (readAt != null
          ? Tick.read
          : deliveredAt != null
              ? Tick.delivered
              : Tick.sent);

  Msg copyWith({Tick? local, bool clearLocal = false, DateTime? readAt}) => Msg(
        id: id,
        sender: sender,
        recipient: recipient,
        body: body,
        createdAt: createdAt,
        deliveredAt: deliveredAt,
        readAt: readAt ?? this.readAt,
        local: clearLocal ? null : (local ?? this.local),
      );
}

class ChatStore extends ChangeNotifier {
  ChatStore() {
    _channel = _db
        .channel('chat')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'chat_messages',
          callback: _onChange,
        )
        .subscribe((status, _) {
      if (status == RealtimeSubscribeStatus.subscribed) load();
    });
    load();
  }

  final _db = Supabase.instance.client;
  late final String me = _db.auth.currentUser!.id;
  final msgs = <String, Msg>{};
  List<Profile> users = [];
  bool loading = true;
  String? error;
  RealtimeChannel? _channel;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _rpc(String fn, [Map<String, dynamic>? params]) async {
    try {
      await _db.rpc(fn, params: params);
    } catch (_) {}
  }

  List<Msg> with_(String peer) => msgs.values
      .where((m) => m.sender == peer || m.recipient == peer)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Msg? last(String peer) => with_(peer).firstOrNull;

  int unread(String peer) => msgs.values
      .where((m) => m.sender == peer && m.recipient == me && m.readAt == null)
      .length;

  Future<void> load() async {
    try {
      await _rpc('chat_mark_delivered');
      final p = await _db.from('profiles').select().order('username');
      final m = await _db
          .from('chat_messages')
          .select()
          .order('created_at', ascending: false)
          .limit(500);
      final keep = msgs.values.where((x) => x.local != null).toList();
      users = [for (final r in p) Profile.fromRow(r)];
      msgs.clear();
      for (final r in m) {
        final x = Msg.fromRow(r);
        msgs[x.id] = x;
      }
      for (final x in keep) {
        msgs.putIfAbsent(x.id, () => x);
      }
      error = null;
    } catch (_) {
      error = 'Gagal memuat. Tarik layar untuk coba lagi.';
    }
    loading = false;
    _notify();
    for (final x in msgs.values.where((x) => x.local == Tick.failed).toList()) {
      unawaited(_push(x));
    }
  }

  void _onChange(PostgresChangePayload payload) {
    final r = payload.newRecord;
    if (r.isEmpty) return;
    final x = Msg.fromRow(r);
    msgs[x.id] = x;
    _notify();
    if (!users.any((u) => u.id == x.sender || u.id == x.recipient)) {
      unawaited(load());
    }
    if (x.recipient == me && x.deliveredAt == null) {
      unawaited(_rpc('chat_mark_delivered'));
    }
  }

  /// Cari username persis. Tidak ada daftar pengguna yang bisa dijelajahi.
  Future<Profile?> find(String username) async {
    final r = await _db.rpc('find_user', params: {'uname': username});
    final list = r as List;
    return list.isEmpty
        ? null
        : Profile.fromRow(list.first as Map<String, dynamic>);
  }

  Future<void> addContact(Profile p) async {
    try {
      await _db.from('contacts').insert({'contact': p.id});
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow;
    }
    await load();
  }

  Future<void> send(String peer, String text) async {
    final body = text.trim();
    if (body.isEmpty) return;
    await _push(Msg(
      id: const Uuid().v4(),
      sender: me,
      recipient: peer,
      body: body,
      createdAt: DateTime.now(),
      local: Tick.pending,
    ));
  }

  Future<void> retry(Msg x) => _push(x);

  /// ID dibuat di klien, jadi kirim ulang tidak menggandakan pesan.
  Future<void> _push(Msg x) async {
    msgs[x.id] = x.copyWith(local: Tick.pending);
    _notify();
    try {
      final r = await _db
          .from('chat_messages')
          .insert({'id': x.id, 'recipient': x.recipient, 'body': x.body})
          .select()
          .single();
      msgs[x.id] = Msg.fromRow(r);
    } on PostgrestException catch (e) {
      msgs[x.id] = e.code == '23505'
          ? x.copyWith(clearLocal: true)
          : x.copyWith(local: Tick.failed);
    } catch (_) {
      msgs[x.id] = x.copyWith(local: Tick.failed);
    }
    _notify();
  }

  Future<void> markRead(String peer) async {
    final list = msgs.values
        .where((m) => m.sender == peer && m.recipient == me && m.readAt == null)
        .toList();
    if (list.isEmpty) return;
    final now = DateTime.now();
    for (final m in list) {
      msgs[m.id] = m.copyWith(readAt: now);
    }
    _notify();
    await _rpc('chat_mark_read', {'peer': peer});
  }

  @override
  void dispose() {
    _disposed = true;
    final c = _channel;
    if (c != null) unawaited(_db.removeChannel(c));
    super.dispose();
  }
}

final chatProvider = ChangeNotifierProvider<ChatStore>((ref) => ChatStore());
