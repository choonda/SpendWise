import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sqflite/sqflite.dart';
import '../models/account.dart';
import '../persistence/database_helper.dart';
import 'base_repository.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) => AccountRepository());

class AccountRepository implements BaseRepository<Account> {
  final DatabaseHelper _dbHelper = DatabaseHelper();


  // In-memory web fallback
  static final List<Account> webAccounts = [];

  @override
  Future<List<Account>> getAll() async {
    if (kIsWeb) {
      return List.from(webAccounts);
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('accounts');
    return List.generate(maps.length, (i) => Account.fromJson(maps[i]));
  }

  @override
  Future<Account?> getById(String id) async {
    if (kIsWeb) {
      try {
        return webAccounts.firstWhere((a) => a.id == id);
      } catch (e) {
        return null;
      }
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'accounts',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Account.fromJson(maps[0]);
    }
    return null;
  }

  @override
  Future<void> create(Account item) async {
    if (kIsWeb) {
      webAccounts.removeWhere((a) => a.id == item.id);
      webAccounts.add(item);
      return;
    }
    final db = await _dbHelper.database;
    await db.insert(
      'accounts',
      item.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

  }

  @override
  Future<void> update(Account item) async {
    if (kIsWeb) {
      webAccounts.removeWhere((a) => a.id == item.id);
      webAccounts.add(item);
      return;
    }
    final db = await _dbHelper.database;
    await db.update(
      'accounts',
      item.toJson(),
      where: 'id = ?',
      whereArgs: [item.id],
    );

  }

  @override
  Future<void> delete(String id) async {
    if (kIsWeb) {
      webAccounts.removeWhere((a) => a.id == id);
      return;
    }
    final db = await _dbHelper.database;
    await db.delete(
      'accounts',
      where: 'id = ?',
      whereArgs: [id],
    );

  }

}
