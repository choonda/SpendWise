import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/transaction.dart';
import '../../../core/repositories/transaction_repository.dart';
import '../../accounts/providers/accounts_provider.dart';

final transactionsProvider = AsyncNotifierProvider<TransactionsNotifier, List<Transaction>>(TransactionsNotifier.new);

class TransactionsNotifier extends AsyncNotifier<List<Transaction>> {
  @override
  Future<List<Transaction>> build() async {
    final repository = ref.watch(transactionRepositoryProvider);
    return await repository.getAll();
  }

  Future<void> addTransaction(Transaction transaction) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(transactionRepositoryProvider);
      await repository.create(transaction);
      ref.invalidate(accountsProvider);
      return await repository.getAll();
    });
  }

  Future<void> updateTransaction(Transaction transaction) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(transactionRepositoryProvider);
      await repository.update(transaction);
      ref.invalidate(accountsProvider);
      return await repository.getAll();
    });
  }

  Future<void> deleteTransaction(String id) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(transactionRepositoryProvider);
      await repository.delete(id);
      ref.invalidate(accountsProvider);
      return await repository.getAll();
    });
  }

}
