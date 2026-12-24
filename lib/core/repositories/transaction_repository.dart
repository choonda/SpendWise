import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:decimal/decimal.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../persistence/database_helper.dart';
import 'account_repository.dart';
import 'base_repository.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) => TransactionRepository());

class TransactionRepository implements BaseRepository<Transaction> {
  final DatabaseHelper _dbHelper = DatabaseHelper();


  static final List<Transaction> _webTransactions = [];

  @override
  Future<List<Transaction>> getAll() async {
    if (kIsWeb) {
      return List.from(_webTransactions);
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'transactions',
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => Transaction.fromJson(maps[i]));
  }

  @override
  Future<Transaction?> getById(String id) async {
    if (kIsWeb) {
      try {
        return _webTransactions.firstWhere((t) => t.id == id);
      } catch (_) {
        return null;
      }
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Transaction.fromJson(maps[0]);
    }
    return null;
  }

  Decimal _getNetChange(Transaction tx) {
    if (tx.type == TransactionType.income) {
      return tx.amount;
    } else {
      return -tx.amount;
    }
  }

  void _updateWebAccountBalance(String accountId, Decimal netChange) {
    for (int i = 0; i < AccountRepository.webAccounts.length; i++) {
      if (AccountRepository.webAccounts[i].id == accountId) {
        final acc = AccountRepository.webAccounts[i];
        AccountRepository.webAccounts[i] = acc.copyWith(balance: acc.balance + netChange);
        return;
      }
    }
  }

  void _applyWebTransactionEffect(Transaction tx, {required bool revert}) {
    final sign = revert ? -Decimal.one : Decimal.one;
    if (tx.type == TransactionType.transfer && tx.toAccountId != null) {
      final creditAmount = tx.toAmount ?? tx.amount;
      _updateWebAccountBalance(tx.accountId, -tx.amount * sign);
      _updateWebAccountBalance(tx.toAccountId!, creditAmount * sign);
    } else {
      _updateWebAccountBalance(tx.accountId, _getNetChange(tx) * sign);
    }
  }

  Future<void> _updateAccountBalance(String accountId, Decimal netChange) async {
    if (kIsWeb) return;
    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'accounts',
        where: 'id = ?',
        whereArgs: [accountId],
      );
      if (maps.isNotEmpty) {
        final account = Account.fromJson(maps[0]);
        final newBalance = account.balance + netChange;
        await db.update(
          'accounts',
          {'balance': newBalance.toString()},
          where: 'id = ?',
          whereArgs: [accountId],
        );
      }
    } catch (_) {}
  }

  Future<void> _applySqliteTransactionEffect(Transaction tx, {required bool revert}) async {
    final sign = revert ? -Decimal.one : Decimal.one;
    if (tx.type == TransactionType.transfer && tx.toAccountId != null) {
      final creditAmount = tx.toAmount ?? tx.amount;
      await _updateAccountBalance(tx.accountId, -tx.amount * sign);
      await _updateAccountBalance(tx.toAccountId!, creditAmount * sign);
    } else {
      await _updateAccountBalance(tx.accountId, _getNetChange(tx) * sign);
    }
  }

  @override
  Future<void> create(Transaction item) async {
    if (kIsWeb) {
      _webTransactions.removeWhere((t) => t.id == item.id);
      _webTransactions.insert(0, item);
      _applyWebTransactionEffect(item, revert: false);
      return;
    }
    final db = await _dbHelper.database;
    await db.insert(
      'transactions',
      item.copyWith(isSynced: false).toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await _applySqliteTransactionEffect(item, revert: false);
  }

  @override
  Future<void> update(Transaction item) async {
    if (kIsWeb) {
      try {
        final oldTx = _webTransactions.firstWhere((t) => t.id == item.id);
        _applyWebTransactionEffect(oldTx, revert: true);
      } catch (_) {}

      _webTransactions.removeWhere((t) => t.id == item.id);
      _webTransactions.insert(0, item);
      _applyWebTransactionEffect(item, revert: false);
      return;
    }

    final oldTx = await getById(item.id);
    if (oldTx != null) {
      await _applySqliteTransactionEffect(oldTx, revert: true);
    }
    await _applySqliteTransactionEffect(item, revert: false);

    final db = await _dbHelper.database;
    await db.update(
      'transactions',
      item.copyWith(isSynced: false).toJson(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  @override
  Future<void> delete(String id) async {
    if (kIsWeb) {
      try {
        final tx = _webTransactions.firstWhere((t) => t.id == id);
        _applyWebTransactionEffect(tx, revert: true);
      } catch (_) {}
      _webTransactions.removeWhere((t) => t.id == id);
      return;
    }

    final tx = await getById(id);
    if (tx != null) {
      await _applySqliteTransactionEffect(tx, revert: true);
    }

    final db = await _dbHelper.database;
    await db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteByAccountId(String accountId) async {
    if (kIsWeb) {
      _webTransactions.removeWhere((t) => t.accountId == accountId);
      return;
    }
    final db = await _dbHelper.database;
    await db.delete(
      'transactions',
      where: 'account_id = ?',
      whereArgs: [accountId],
    );

  }



  Future<List<Transaction>> getByAccountId(String accountId) async {
    if (kIsWeb) {
      return _webTransactions.where((t) => t.accountId == accountId).toList();
    }
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'transactions',
      where: 'account_id = ?',
      orderBy: 'created_at DESC',
      whereArgs: [accountId],
    );
    return List.generate(maps.length, (i) => Transaction.fromJson(maps[i]));
  }
}
