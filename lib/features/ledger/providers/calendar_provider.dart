import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/transaction.dart';
import 'transactions_provider.dart';

final calendarProvider = Provider<Map<DateTime, List<Transaction>>>((ref) {
  final transactionsAsync = ref.watch(transactionsProvider);
  return transactionsAsync.when(
    data: (transactions) {
      final map = <DateTime, List<Transaction>>{};
      for (var tx in transactions) {
        // Use only the date part for grouping
        final date = DateTime(tx.createdAt.year, tx.createdAt.month, tx.createdAt.day);
        map.putIfAbsent(date, () => []).add(tx);
      }
      return map;
    },
    loading: () => {},
    error: (err, stack) => {},
  );
});

final dailySummaryProvider = Provider.family<DaySummary, DateTime>((ref, date) {
  final calendar = ref.watch(calendarProvider);
  final transactions = calendar[DateTime(date.year, date.month, date.day)] ?? [];

  var income = Decimal.zero;
  var expense = Decimal.zero;

  for (var tx in transactions) {
    if (tx.type == TransactionType.income) {
      income += tx.amount;
    } else if (tx.type == TransactionType.expense) {
      expense += tx.amount;
    }
  }

  return DaySummary(income: income, expense: expense);
});

/// Summary for a specific day
class DaySummary {
  final Decimal income;
  final Decimal expense;

  DaySummary({required this.income, required this.expense});
}
