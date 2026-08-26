import '../models/invoice.dart';
import '../models/line_item.dart';
import 'database_helper.dart';

class InvoiceRepository {
  Future<List<Invoice>> getAll() async {
    final db = await DatabaseHelper.instance.database;
    final invoiceRows = await db.query('invoices', orderBy: 'invoice_date DESC');
    final lineItemRows = await db.query('line_items');

    final lineItemsByInvoiceId = <int, List<LineItem>>{};
    for (final row in lineItemRows) {
      final item = LineItem.fromMap(row);
      lineItemsByInvoiceId.putIfAbsent(item.invoiceId!, () => []).add(item);
    }

    return invoiceRows
        .map((row) => Invoice.fromMap(row, lineItems: lineItemsByInvoiceId[row['id'] as int] ?? const []))
        .toList();
  }

  Future<Invoice?> getById(int id) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('invoices', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final lineItemRows = await db.query('line_items', where: 'invoice_id = ?', whereArgs: [id]);
    final lineItems = lineItemRows.map(LineItem.fromMap).toList();
    return Invoice.fromMap(rows.first, lineItems: lineItems);
  }

  Future<Invoice> create(Invoice invoice) async {
    final db = await DatabaseHelper.instance.database;
    return db.transaction((txn) async {
      final id = await txn.insert('invoices', invoice.toMap()..remove('id'));
      for (final item in invoice.lineItems) {
        await txn.insert('line_items', {
          'invoice_id': id,
          'description': item.description,
          'qty': item.qty,
          'amount': item.amount,
        });
      }
      return Invoice(
        id: id,
        invoiceNumber: invoice.invoiceNumber,
        invoiceDate: invoice.invoiceDate,
        paymentTermsDays: invoice.paymentTermsDays,
        clientId: invoice.clientId,
        currency: invoice.currency,
        isPerHour: invoice.isPerHour,
        isPaid: invoice.isPaid,
        bankName: invoice.bankName,
        accountName: invoice.accountName,
        bsbSwift: invoice.bsbSwift,
        accountNumber: invoice.accountNumber,
        wisePaypal: invoice.wisePaypal,
        lineItems: invoice.lineItems,
      );
    });
  }

  Future<void> update(Invoice invoice) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      await txn.update('invoices', invoice.toMap(), where: 'id = ?', whereArgs: [invoice.id]);
      await txn.delete('line_items', where: 'invoice_id = ?', whereArgs: [invoice.id]);
      for (final item in invoice.lineItems) {
        await txn.insert('line_items', {
          'invoice_id': invoice.id,
          'description': item.description,
          'qty': item.qty,
          'amount': item.amount,
        });
      }
    });
  }

  Future<void> setPaid(int id, bool isPaid) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'invoices',
      {'is_paid': isPaid ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('invoices', where: 'id = ?', whereArgs: [id]);
  }

  Future<bool> isInvoiceNumberTaken(String invoiceNumber, {int? excludingId}) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'invoices',
      where: excludingId == null ? 'invoice_number = ?' : 'invoice_number = ? AND id != ?',
      whereArgs: excludingId == null ? [invoiceNumber] : [invoiceNumber, excludingId],
    );
    return rows.isNotEmpty;
  }
}
