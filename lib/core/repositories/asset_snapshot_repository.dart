import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sqflite/sqflite.dart';
import 'package:decimal/decimal.dart';
import '../models/asset_snapshot.dart';
import '../persistence/database_helper.dart';
import 'base_repository.dart';

final assetSnapshotRepositoryProvider = Provider<AssetSnapshotRepository>((ref) => AssetSnapshotRepository());

class AssetSnapshotRepository implements BaseRepository<AssetSnapshot> {
  final DatabaseHelper _dbHelper = DatabaseHelper();


  // In-memory web fallback snapshots matching seeder data
  static final List<AssetSnapshot> _webSnapshots = List.generate(6, (i) {
    final date = DateTime(2026, 5, 28).subtract(Duration(days: i * 7));
    final amount = -30.0 + (i * 3.24);
    return AssetSnapshot(
      id: 'snap_$i',
      accountId: 'cash_account_id_123',
      amountRaw: Decimal.parse(amount.toStringAsFixed(2)),
      currency: 'MYR',
      amountInMYR: Decimal.parse(amount.toStringAsFixed(2)),
      createdAt: date,
    );
  });

  @override
  Future<List<AssetSnapshot>> getAll() async {
    if (kIsWeb) {
      return List.from(_webSnapshots);
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'asset_snapshots',
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => AssetSnapshot.fromJson(maps[i]));
  }

  @override
  Future<AssetSnapshot?> getById(String id) async {
    if (kIsWeb) {
      try {
        return _webSnapshots.firstWhere((s) => s.id == id);
      } catch (_) {
        return null;
      }
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'asset_snapshots',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return AssetSnapshot.fromJson(maps[0]);
    }
    return null;
  }

  @override
  Future<void> create(AssetSnapshot item) async {
    if (kIsWeb) {
      _webSnapshots.removeWhere((s) => s.id == item.id);
      _webSnapshots.add(item);
      return;
    }
    final db = await _dbHelper.database;
    await db.insert(
      'asset_snapshots',
      item.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

  }

  @override
  Future<void> update(AssetSnapshot item) async {
    if (kIsWeb) {
      _webSnapshots.removeWhere((s) => s.id == item.id);
      _webSnapshots.add(item);
      return;
    }
    final db = await _dbHelper.database;
    await db.update(
      'asset_snapshots',
      item.toJson(),
      where: 'id = ?',
      whereArgs: [item.id],
    );

  }

  @override
  Future<void> delete(String id) async {
    if (kIsWeb) {
      _webSnapshots.removeWhere((s) => s.id == id);
      return;
    }
    final db = await _dbHelper.database;
    await db.delete(
      'asset_snapshots',
      where: 'id = ?',
      whereArgs: [id],
    );

  }



  Future<List<AssetSnapshot>> getByAccountId(String accountId) async {
    if (kIsWeb) {
      return _webSnapshots.where((s) => s.accountId == accountId).toList();
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'asset_snapshots',
      where: 'account_id = ?',
      orderBy: 'created_at DESC',
      whereArgs: [accountId],
    );
    return List.generate(maps.length, (i) => AssetSnapshot.fromJson(maps[i]));
  }
}
