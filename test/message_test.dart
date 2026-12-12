import 'package:flutter_test/flutter_test.dart';
import 'package:zapp/features/chat/chat_store.dart';

Msg msg({DateTime? d, DateTime? r, Tick? l}) => Msg(
      id: '1',
      sender: 'a',
      recipient: 'b',
      body: 'hai',
      createdAt: DateTime(2026),
      deliveredAt: d,
      readAt: r,
      local: l,
    );

void main() {
  test('status centang', () {
    final t = DateTime(2026);
    expect(msg().tick, Tick.sent);
    expect(msg(d: t).tick, Tick.delivered);
    expect(msg(d: t, r: t).tick, Tick.read);
    expect(msg(l: Tick.pending).tick, Tick.pending);
    expect(msg(l: Tick.failed).tick, Tick.failed);
  });

  test('baris server menjadi Msg', () {
    final m = Msg.fromRow({
      'id': 'x',
      'sender': 'a',
      'recipient': 'b',
      'body': 'halo',
      'created_at': '2026-12-12T01:00:00Z',
      'delivered_at': null,
      'read_at': '2026-12-12T01:05:00Z',
    });
    expect(m.tick, Tick.read);
    expect(m.body, 'halo');
  });
}
