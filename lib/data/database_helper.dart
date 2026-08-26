import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  Database? _db;
  Future<Database>? _initializing;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _initializing ??= _initDatabase();
    _db = await _initializing;
    return _db!;
  }

  Future<Database> _initDatabase() async {
    // sqflite has no native macOS implementation, so route it through the
    // FFI (sqlite3) backend there; Android uses the default plugin backend.
    if (Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'offline_invoicing.db');
    return openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE invoices ADD COLUMN is_per_hour INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute("ALTER TABLE clients ADD COLUMN ceo_name TEXT NOT NULL DEFAULT ''");
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE reminder_settings (
          id INTEGER PRIMARY KEY,
          frequency TEXT NOT NULL DEFAULT 'none',
          date_time TEXT NOT NULL DEFAULT '2000-01-01T09:00:00.000'
        )
      ''');
      await db.insert('reminder_settings', {'id': 1});
    }
    if (oldVersion < 5) {
      // Guard against a partially-migrated database where the column was already
      // added but the schema version wasn't advanced.
      if (!await _columnExists(db, 'invoices', 'is_paid')) {
        await db.execute('ALTER TABLE invoices ADD COLUMN is_paid INTEGER NOT NULL DEFAULT 0');
      }
    }
  }

  Future<bool> _columnExists(Database db, String table, String column) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    return columns.any((row) => row['name'] == column);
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
        ceo_name TEXT NOT NULL DEFAULT '',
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
        is_per_hour INTEGER NOT NULL DEFAULT 0,
        is_paid INTEGER NOT NULL DEFAULT 0,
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

    await db.execute('''
      CREATE TABLE reminder_settings (
        id INTEGER PRIMARY KEY,
        frequency TEXT NOT NULL DEFAULT 'none',
        date_time TEXT NOT NULL DEFAULT '2000-01-01T09:00:00.000'
      )
    ''');

    await db.insert('business_profile', {'id': 1});
    await db.insert('reminder_settings', {'id': 1});
  }
}
