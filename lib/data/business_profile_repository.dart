import '../models/business_profile.dart';
import 'database_helper.dart';

class BusinessProfileRepository {
  Future<BusinessProfile> get() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('business_profile', where: 'id = ?', whereArgs: [1]);
    if (rows.isEmpty) {
      const profile = BusinessProfile();
      await db.insert('business_profile', profile.toMap());
      return profile;
    }
    return BusinessProfile.fromMap(rows.first);
  }

  Future<void> save(BusinessProfile profile) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'business_profile',
      profile.toMap(),
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  /// Reserves and returns the next invoice number (e.g. "INV-0001"), advancing the counter.
  Future<String> reserveNextInvoiceNumber() async {
    final db = await DatabaseHelper.instance.database;
    final profile = await get();
    final number = profile.nextInvoiceNumber;
    await db.update(
      'business_profile',
      {'next_invoice_number': number + 1},
      where: 'id = ?',
      whereArgs: [1],
    );
    return 'INV-${number.toString().padLeft(4, '0')}';
  }
}
