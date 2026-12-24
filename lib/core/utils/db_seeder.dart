import 'package:flutter/foundation.dart';
import '../persistence/database_helper.dart';

class DbSeeder {
  static Future<void> seedIfEmpty() async {
    if (kIsWeb) return; // Skip on web
    try {
      final db = await DatabaseHelper().database;
      
      // Clean up previously seeded mock data
      await db.delete('accounts', where: 'id = ?', whereArgs: ['cash_account_id_123']);
      await db.delete('transactions', where: 'id IN (?, ?)', whereArgs: ['tx_trans_1', 'tx_food_2']);
      await db.delete('asset_snapshots', where: 'id LIKE ?', whereArgs: ['snap_%']);
      await db.delete('bill_splits', where: 'id = ?', whereArgs: ['split_1']);
      await db.delete('debtors', where: 'bill_split_id = ?', whereArgs: ['split_1']);
    } catch (e) {
      // Ignore errors in database cleanup
    }
  }
}
