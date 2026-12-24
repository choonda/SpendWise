import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/repositories/asset_snapshot_repository.dart';

final netWorthHistoryProvider = FutureProvider<List<NetWorthPoint>>((ref) async {
  final repository = ref.watch(assetSnapshotRepositoryProvider);
  final snapshots = await repository.getAll();

  // Group by date and sum amountInMYR
  final grouped = <DateTime, Decimal>{};
  for (var s in snapshots) {
    // Group by date only
    final date = DateTime(s.createdAt.year, s.createdAt.month, s.createdAt.day);
    grouped[date] = (grouped[date] ?? Decimal.zero) + s.amountInMYR;
  }

  final sortedDates = grouped.keys.toList()..sort();
  return sortedDates.map((date) => NetWorthPoint(date: date, amount: grouped[date]!)).toList();
});

class NetWorthPoint {
  final DateTime date;
  final Decimal amount;

  NetWorthPoint({required this.date, required this.amount});
}
