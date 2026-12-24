import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../ledger/providers/transactions_provider.dart';
import '../../../core/models/transaction.dart';
import '../../../core/providers/exchange_rates_provider.dart';

// Riverpod Notifiers to manage selected month and calendar focus day
class SelectedMonthNotifier extends Notifier<int> {
  @override
  int build() => DateTime.now().month; // Set to current month dynamically

  void set(int val) {
    if (state != val) state = val;
  }

  void resetToCurrentMonth() {
    final currentMonth = DateTime.now().month;
    if (state != currentMonth) {
      state = currentMonth;
    }
  }
}

final selectedMonthProvider = NotifierProvider<SelectedMonthNotifier, int>(SelectedMonthNotifier.new);

class CalendarFocusedDayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void set(DateTime val) {
    final normalized = DateTime(val.year, val.month, val.day);
    if (state.year != normalized.year ||
        state.month != normalized.month ||
        state.day != normalized.day) {
      state = normalized;
    }
  }

  void resetToToday() {
    set(DateTime.now());
  }
}

final calendarFocusedDayProvider = NotifierProvider<CalendarFocusedDayNotifier, DateTime>(CalendarFocusedDayNotifier.new);

class BreakdownTypeNotifier extends Notifier<TransactionType> {
  @override
  TransactionType build() => TransactionType.expense;

  void set(TransactionType val) => state = val;
}

final breakdownTypeProvider = NotifierProvider<BreakdownTypeNotifier, TransactionType>(BreakdownTypeNotifier.new);

final spendingByCategoryProvider = FutureProvider<Map<String, Decimal>>((ref) async {
  final transactions = await ref.watch(transactionsProvider.future);
  final ratesState = await ref.watch(exchangeRatesProvider.future);
  final selectedMonth = ref.watch(selectedMonthProvider);
  final selectedYear = ref.watch(calendarFocusedDayProvider.select((d) => d.year));
  final breakdownType = ref.watch(breakdownTypeProvider);

  final map = <String, Decimal>{};
  for (var tx in transactions) {
    // Filter to only transactions of matching type logged in the selected month and year
    if (tx.type == breakdownType &&
        tx.createdAt.month == selectedMonth &&
        tx.createdAt.year == selectedYear) {
      final amountInMYR = ratesState.toMYR(tx.amount, tx.currency);
      map[tx.category] = (map[tx.category] ?? Decimal.zero) + amountInMYR;
    }
  }
  return map;
});
