import 'package:flutter_test/flutter_test.dart';

import 'package:offline_invoicing_app/main.dart';

void main() {
  testWidgets('App loads with bottom navigation for Invoices, Clients, Profile', (WidgetTester tester) async {
    await tester.pumpWidget(const InvoicingApp());
    await tester.pumpAndSettle();

    expect(find.text('Invoices'), findsWidgets);
    expect(find.text('Clients'), findsWidgets);
    expect(find.text('Profile'), findsOneWidget);
  });
}
