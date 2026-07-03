import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'offline_invoicing.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE business_profile (
        id INTEGER PRIMARY KEY,
        business_name TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        city_state_postcode TEXT NOT NULL DEFAULT '',
        country TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        bank_name TEXT NOT NULL DEFAULT '',
        account_name TEXT NOT NULL DEFAULT '',
        bsb_swift TEXT NOT NULL DEFAULT '',
        account_number TEXT NOT NULL DEFAULT '',
        wise_paypal TEXT NOT NULL DEFAULT '',
        currency TEXT NOT NULL DEFAULT 'USD',
        payment_terms_days INTEGER NOT NULL DEFAULT 14,
        next_invoice_number INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE clients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        company_name TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        city_state TEXT NOT NULL DEFAULT '',
        country TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT NOT NULL UNIQUE,
        invoice_date TEXT NOT NULL,
        payment_terms_days INTEGER NOT NULL DEFAULT 14,
        client_id INTEGER NOT NULL,
        currency TEXT NOT NULL DEFAULT 'USD',
        bank_name TEXT NOT NULL DEFAULT '',
        account_name TEXT NOT NULL DEFAULT '',
        bsb_swift TEXT NOT NULL DEFAULT '',
        account_number TEXT NOT NULL DEFAULT '',
        wise_paypal TEXT NOT NULL DEFAULT '',
        total_due REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (client_id) REFERENCES clients (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE line_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        qty REAL NOT NULL DEFAULT 0,
        amount REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE CASCADE
      )
    ''');

    await db.insert('business_profile', {'id': 1});
  }
}
