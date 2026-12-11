import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zapp/app.dart';

void main() {
  testWidgets('halaman chat dan pengaturan tampil', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ZappApp()));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada chat'), findsOneWidget);
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Mode ringan'), findsOneWidget);
  });
}
