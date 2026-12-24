import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sqflite/sqflite.dart';
import '../models/fixed_deposit.dart';
import '../persistence/database_helper.dart';
import 'base_repository.dart';

final fixedDepositRepositoryProvider = Provider<FixedDepositRepository>((ref) => FixedDepositRepository());

class FixedDepositRepository implements BaseRepository<FixedDeposit> {
  final DatabaseHelper _dbHelper = DatabaseHelper();


  // In-memory web fallback
  static final List<FixedDeposit> _webDeposits = [];

  @override
  Future<List<FixedDeposit>> getAll() async {
    if (kIsWeb) {
      return List.from(_webDeposits);
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('fixed_deposits');
    return List.generate(maps.length, (i) => FixedDeposit.fromJson(maps[i]));
  }

  @override
  Future<FixedDeposit?> getById(String id) async {
    if (kIsWeb) {
      try {
        return _webDeposits.firstWhere((d) => d.id == id);
      } catch (_) {
        return null;
      }
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'fixed_deposits',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return FixedDeposit.fromJson(maps[0]);
    }
    return null;
  }

  @override
  Future<void> create(FixedDeposit item) async {
    if (kIsWeb) {
      _webDeposits.removeWhere((d) => d.id == item.id);
      _webDeposits.add(item);
      return;
    }
    final db = await _dbHelper.database;
    await db.insert(
      'fixed_deposits',
      item.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

  }

  @override
  Future<void> update(FixedDeposit item) async {
    if (kIsWeb) {
      _webDeposits.removeWhere((d) => d.id == item.id);
      _webDeposits.add(item);
      return;
    }
    final db = await _dbHelper.database;
    await db.update(
      'fixed_deposits',
      item.toJson(),
      where: 'id = ?',
      whereArgs: [item.id],
    );

  }

  @override
  Future<void> delete(String id) async {
    if (kIsWeb) {
      _webDeposits.removeWhere((d) => d.id == id);
      return;
    }
    final db = await _dbHelper.database;
    await db.delete(
      'fixed_deposits',
      where: 'id = ?',
      whereArgs: [id],
    );

  }



  Future<List<FixedDeposit>> getByAccountId(String accountId) async {
    if (kIsWeb) {
      return _webDeposits.where((d) => d.accountId == accountId).toList();
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'fixed_deposits',
      where: 'account_id = ?',
      whereArgs: [accountId],
    );
    return List.generate(maps.length, (i) => FixedDeposit.fromJson(maps[i]));
  }
}
