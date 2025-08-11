import 'dart:io';
import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();
  Database? _db;
  Database get db => _db!;

  Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'tradeledger.db');
    _db = await openDatabase(path, version: 2, onCreate: _onCreate, onUpgrade: _onUpgrade);
    await _seedIfEmpty();
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        currency TEXT NOT NULL
      );
    ''');
    await db.execute('''
      CREATE TABLE instruments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        symbol TEXT NOT NULL,
        exchange TEXT NOT NULL,
        type TEXT NOT NULL,
        tick_size INTEGER NOT NULL
      );
    ''');
    await db.execute('''
      CREATE TABLE transactions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        datetime TEXT NOT NULL,
        memo TEXT NOT NULL,
        external_ref TEXT NOT NULL,
        tags TEXT NOT NULL
      );
    ''');
    await db.execute('''
      CREATE TABLE splits(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id INTEGER NOT NULL,
        account_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        quantity REAL,
        instrument_id INTEGER,
        lot_id INTEGER,
        FOREIGN KEY(transaction_id) REFERENCES transactions(id)
      );
    ''');
    await db.execute('''
      CREATE TABLE lots(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        instrument_id INTEGER NOT NULL,
        open_qty REAL NOT NULL,
        avg_cost REAL NOT NULL,
        status TEXT NOT NULL,
        opened_at TEXT NOT NULL,
        closed_at TEXT
      );
    ''');
    await db.execute('''
      CREATE TABLE prices(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        instrument_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        close REAL NOT NULL
      );
    ''');
    await db.execute('''
      CREATE TABLE sync_queue(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        table_name TEXT NOT NULL,
        op TEXT NOT NULL DEFAULT 'insert',
        payload TEXT NOT NULL,
        created_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0
      );
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sync_queue(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          table_name TEXT NOT NULL,
          op TEXT NOT NULL DEFAULT 'insert',
          payload TEXT NOT NULL,
          created_at TEXT NOT NULL,
          synced INTEGER NOT NULL DEFAULT 0
        );
      ''');
    }
  }

  Future<void> _seedIfEmpty() async {
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM accounts')) ?? 0;
    if (count == 0) {
      await db.insert('accounts', Account(name: 'Assets:Bank', type: AccountType.asset).toMap());
      await db.insert('accounts', Account(name: 'Assets:Broker Cash', type: AccountType.asset).toMap());
      await db.insert('accounts', Account(name: 'Income:Realized P&L', type: AccountType.income).toMap());
      await db.insert('accounts', Account(name: 'Expenses:Brokerage', type: AccountType.expense).toMap());
      await db.insert('accounts', Account(name: 'Expenses:Taxes:STT', type: AccountType.expense).toMap());
      await db.insert('accounts', Account(name: 'Expenses:Taxes:GST', type: AccountType.expense).toMap());
      await db.insert('accounts', Account(name: 'Expenses:Taxes:Stamp', type: AccountType.expense).toMap());
      await db.insert('accounts', Account(name: 'Assets:Trading Inventory', type: AccountType.asset).toMap());
    }
  }

  // --- Simple sync queue helpers ---
  Future<void> enqueue(String table, Map<String, Object?> payload, {String op = 'insert'}) async {
    await db.insert('sync_queue', {
      'table_name': table,
      'op': op,
      'payload': jsonEncode(payload),
      'created_at': DateTime.now().toIso8601String(),
      'synced': 0,
    });
  }

  Future<List<Map<String, Object?>>> pendingQueue() async => await db.query('sync_queue', where: 'synced = 0', orderBy: 'id ASC');
  Future<void> markSynced(int id) async => await db.update('sync_queue', {'synced': 1}, where: 'id = ?', whereArgs: [id]);

  // Convenience getters
  Future<int> accountIdByName(String name) async {
    final rows = await db.query('accounts', where: 'name = ?', whereArgs: [name], limit: 1);
    if (rows.isEmpty) throw Exception('Account not found: $name');
    return rows.first['id'] as int;
  }
}
