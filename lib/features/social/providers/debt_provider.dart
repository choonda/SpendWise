import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/social_debt.dart';
import '../../../core/repositories/debt_repository.dart';

final billSplitsProvider = AsyncNotifierProvider<BillSplitsNotifier, List<BillSplit>>(BillSplitsNotifier.new);

class BillSplitsNotifier extends AsyncNotifier<List<BillSplit>> {
  @override
  Future<List<BillSplit>> build() async {
    final repository = ref.watch(debtRepositoryProvider);
    return await repository.getAllBillSplits();
  }

  Future<void> createSplit(BillSplit split, List<Debtor> debtors) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(debtRepositoryProvider);
      await repository.createBillSplit(split, debtors);
      ref.invalidate(allDebtorsProvider);
      return await repository.getAllBillSplits();
    });
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(debtRepositoryProvider);
      return await repository.getAllBillSplits();
    });
  }
}

final debtorsForSplitProvider = FutureProvider.family<List<Debtor>, String>((ref, splitId) async {
  final allDebtors = await ref.watch(allDebtorsProvider.future);
  return allDebtors.where((d) => d.billSplitId == splitId).toList();
});

final allDebtorsProvider = AsyncNotifierProvider<AllDebtorsNotifier, List<Debtor>>(AllDebtorsNotifier.new);

class AllDebtorsNotifier extends AsyncNotifier<List<Debtor>> {
  @override
  Future<List<Debtor>> build() async {
    final repository = ref.watch(debtRepositoryProvider);
    return await repository.getAllDebtors();
  }

  Future<void> markAsPaid(String debtorId, bool isPaid) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(debtRepositoryProvider);
      await repository.updateDebtorStatus(debtorId, isPaid);
      return await repository.getAllDebtors();
    });
  }
}
