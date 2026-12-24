import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (kIsWeb) {
      // Return a dummy database or throw a more helpful error for web
      throw UnsupportedError('sqflite does not support web. Please use a mobile device.');
    }
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'money_tracker.db');

    return await openDatabase(
      path,
      version: 5,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE transactions ADD COLUMN is_synced INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE accounts ADD COLUMN include_in_total INTEGER NOT NULL DEFAULT 1');
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE transactions ADD COLUMN to_account_id TEXT');
    }
    if (oldVersion < 5) {
      await db.execute('ALTER TABLE transactions ADD COLUMN to_amount TEXT');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Account Table
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance TEXT NOT NULL DEFAULT '0.00',
        currency TEXT NOT NULL DEFAULT 'MYR',
        include_in_total INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Fixed Deposit Table
    await db.execute('''
      CREATE TABLE fixed_deposits (
        id TEXT PRIMARY KEY,
        account_id TEXT NOT NULL,
        amount TEXT NOT NULL,
        start_date TEXT NOT NULL,
        expiry_date TEXT NOT NULL,
        interest_rate TEXT NOT NULL,
        is_notified INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (account_id) REFERENCES accounts (id) ON DELETE CASCADE
      )
    ''');

    // Asset Snapshot Table
    await db.execute('''
      CREATE TABLE asset_snapshots (
        id TEXT PRIMARY KEY,
        account_id TEXT NOT NULL,
        amount_raw TEXT NOT NULL,
        currency TEXT NOT NULL,
        amount_in_myr TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts (id) ON DELETE CASCADE
      )
    ''');

    // Exchange Rate Cache Table
    await db.execute('''
      CREATE TABLE exchange_rates (
        id TEXT PRIMARY KEY,
        currency_code TEXT UNIQUE NOT NULL,
        rate_to_myr TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Transaction Ledger Table
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        account_id TEXT NOT NULL,
        to_account_id TEXT,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        amount TEXT NOT NULL,
        to_amount TEXT,
        currency TEXT NOT NULL DEFAULT 'MYR',
        note TEXT,
        created_at TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (account_id) REFERENCES accounts (id) ON DELETE CASCADE
      )
    ''');

    // Split Bill Master Table
    await db.execute('''
      CREATE TABLE bill_splits (
        id TEXT PRIMARY KEY,
        total_amount TEXT NOT NULL,
        description TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // Debtor Breakdown Table
    await db.execute('''
      CREATE TABLE debtors (
        id TEXT PRIMARY KEY,
        bill_split_id TEXT NOT NULL,
        name TEXT NOT NULL,
        amount TEXT NOT NULL,
        is_paid INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (bill_split_id) REFERENCES bill_splits (id) ON DELETE CASCADE
      )
    ''');
  }
}
