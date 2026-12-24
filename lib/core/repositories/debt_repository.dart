import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../models/social_debt.dart';
import '../persistence/database_helper.dart';

final debtRepositoryProvider = Provider<DebtRepository>((ref) => DebtRepository());

class DebtRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper();


  // In-memory web fallback lists
  static final List<BillSplit> _webBillSplits = [];
  static final List<Debtor> _webDebtors = [];

  // --- Bill Split CRUD ---

  Future<List<BillSplit>> getAllBillSplits() async {
    if (kIsWeb) {
      return List.from(_webBillSplits);
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'bill_splits',
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => BillSplit.fromJson(maps[i]));
  }

  Future<void> createBillSplit(BillSplit split, List<Debtor> debtors) async {
    if (kIsWeb) {
      _webBillSplits.insert(0, split);
      _webDebtors.addAll(debtors);
      return;
    }
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert('bill_splits', split.toJson());
      for (var debtor in debtors) {
        await txn.insert('debtors', debtor.toJson());
      }
    });


  }

  // --- Debtor CRUD ---

  Future<List<Debtor>> getDebtorsForSplit(String billSplitId) async {
    if (kIsWeb) {
      return _webDebtors.where((d) => d.billSplitId == billSplitId).toList();
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'debtors',
      where: 'bill_split_id = ?',
      whereArgs: [billSplitId],
    );
    return List.generate(maps.length, (i) => Debtor.fromJson(maps[i]));
  }

  Future<List<Debtor>> getAllDebtors() async {
    if (kIsWeb) {
      return List.from(_webDebtors);
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('debtors');
    return List.generate(maps.length, (i) => Debtor.fromJson(maps[i]));
  }

  Future<void> updateDebtorStatus(String debtorId, bool isPaid) async {
    if (kIsWeb) {
      final idx = _webDebtors.indexWhere((d) => d.id == debtorId);
      if (idx != -1) {
        _webDebtors[idx] = _webDebtors[idx].copyWith(isPaid: isPaid);
      }
      return;
    }
    final db = await _dbHelper.database;
    await db.update(
      'debtors',
      {'is_paid': isPaid ? 1 : 0},
      where: 'id = ?',
      whereArgs: [debtorId],
    );


  }


}
