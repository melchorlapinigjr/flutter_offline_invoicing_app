import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:offline_invoicing_app/main.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('App loads with bottom navigation for Invoices, Clients, Profile', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(const InvoicingApp());

      // Real sqflite_common_ffi calls resolve on the real event loop, so poll
      // with real delays rather than pumpAndSettle (which drives a fake clock).
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump();
      }

      expect(find.text('Invoices'), findsWidgets);
      expect(find.text('Clients'), findsWidgets);
      expect(find.text('Profile'), findsOneWidget);
    });
  });
}
