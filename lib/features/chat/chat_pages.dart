import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/glass.dart';
import 'chat_store.dart';

class ChatListPage extends ConsumerWidget {
  const ChatListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(chatProvider);
    if (s.loading) return const Center(child: CircularProgressIndicator());
    final others = s.users.where((u) => u.id != s.me).toList()
      ..sort((a, b) {
        final x = s.last(a.id)?.createdAt, y = s.last(b.id)?.createdAt;
        if (x != null && y != null) return y.compareTo(x);
        if (x != null) return -1;
        if (y != null) return 1;
        return a.username.compareTo(b.username);
      });
    return RefreshIndicator(
      onRefresh: s.load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          if (s.error != null) Text(s.error!),
          if (others.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 120),
              child: Column(
                children: [
                  const Text('Belum ada kontak. Cari username temanmu.'),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: () => context.push('/tambah'),
                    child: const Text('Tambah kontak'),
                  ),
                ],
              ),
            ),
          for (final u in others)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Glass(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(u.title.substring(0, 1).toUpperCase()),
                  ),
                  title: Text(u.title),
                  subtitle: Text(
                    s.last(u.id)?.body ?? '@${u.username}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: s.unread(u.id) > 0
                      ? Badge(label: Text('${s.unread(u.id)}'))
                      : null,
                  onTap: () => context.push('/chat/${u.id}'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AddContactPage extends ConsumerStatefulWidget {
  const AddContactPage({super.key});

  @override
  ConsumerState<AddContactPage> createState() => _AddContactPageState();
}

class _AddContactPageState extends ConsumerState<AddContactPage> {
  final name = TextEditingController();
  Profile? found;
  String? message;
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> search() async {
    final q = name.text.trim().toLowerCase();
    if (q.isEmpty) return;
    setState(() {
      busy = true;
      found = null;
      message = null;
    });
    Profile? result;
    String? note;
    try {
      result = await ref.read(chatProvider).find(q);
      if (result == null) note = 'Username tidak ditemukan.';
    } catch (_) {
      note = 'Gagal mencari. Cek internet.';
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      found = result;
      message = note;
    });
  }

  Future<void> add(Profile p) async {
    setState(() => busy = true);
    try {
      await ref.read(chatProvider).addContact(p);
      if (mounted) context.pushReplacement('/chat/${p.id}');
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          message = 'Gagal menambah kontak.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = found;
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah kontak')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Glass(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: name,
                    autocorrect: false,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => search(),
                    decoration: const InputDecoration(labelText: 'Username teman'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: busy ? null : search,
                    child: const Text('Cari'),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 12),
                    Text(message!),
                  ],
                ],
              ),
            ),
          ),
          if (p != null) ...[
            const SizedBox(height: 12),
            Glass(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(p.title.substring(0, 1).toUpperCase()),
                ),
                title: Text(p.title),
                subtitle: Text('@${p.username}'),
                trailing: FilledButton(
                  onPressed: busy ? null : () => add(p),
                  child: const Text('Tambah'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ChatRoomPage extends ConsumerStatefulWidget {
  const ChatRoomPage({super.key, required this.peerId});

  final String peerId;

  @override
  ConsumerState<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends ConsumerState<ChatRoomPage>
    with WidgetsBindingObserver {
  final text = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    text.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.read(chatProvider).load();
  }

  void send() {
    ref.read(chatProvider).send(widget.peerId, text.text);
    text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(chatProvider);
    final peer = s.users.where((u) => u.id == widget.peerId).firstOrNull;
    final list = s.with_(widget.peerId);
    final life = WidgetsBinding.instance.lifecycleState;
    if (life == null || life == AppLifecycleState.resumed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) s.markRead(widget.peerId);
      });
    }
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(peer?.title ?? 'Chat')),
      body: Column(
        children: [
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('Belum ada pesan. Sapa duluan.'))
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final m = list[i];
                      final mine = m.sender == s.me;
                      return Align(
                        alignment:
                            mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
                          ),
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                            decoration: BoxDecoration(
                              color: mine
                                  ? scheme.primaryContainer
                                  : scheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(m.body),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${m.createdAt.hour.toString().padLeft(2, '0')}:'
                                      '${m.createdAt.minute.toString().padLeft(2, '0')}',
                                      style: Theme.of(context).textTheme.labelSmall,
                                    ),
                                    if (mine) ...[
                                      const SizedBox(width: 4),
                                      _TickIcon(m, onRetry: () => s.retry(m)),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Glass(
                radius: 24,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: text,
                        minLines: 1,
                        maxLines: 5,
                        maxLength: 4000,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Ketik pesan',
                          counterText: '',
                          contentPadding: EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: send,
                      icon: const Icon(Icons.send),
                      tooltip: 'Kirim',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TickIcon extends StatelessWidget {
  const _TickIcon(this.m, {required this.onRetry});

  final Msg m;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return switch (m.tick) {
      Tick.pending => const Icon(Icons.schedule, size: 14, semanticLabel: 'Mengirim'),
      Tick.failed => GestureDetector(
          onTap: onRetry,
          child: Icon(
            Icons.error_outline,
            size: 16,
            color: Theme.of(context).colorScheme.error,
            semanticLabel: 'Gagal, ketuk untuk kirim ulang',
          ),
        ),
      Tick.sent => const Icon(Icons.done, size: 14, semanticLabel: 'Terkirim'),
      Tick.delivered =>
        const Icon(Icons.done_all, size: 14, semanticLabel: 'Sampai'),
      Tick.read => const Icon(
          Icons.done_all,
          size: 14,
          color: Color(0xFF34B7F1),
          semanticLabel: 'Dibaca',
        ),
    };
  }
}
