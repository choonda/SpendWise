import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/account.dart';
import '../../../core/repositories/account_repository.dart';
import '../../../core/repositories/transaction_repository.dart';
import '../../ledger/providers/transactions_provider.dart';

final accountsProvider = AsyncNotifierProvider<AccountsNotifier, List<Account>>(AccountsNotifier.new);

class AccountsNotifier extends AsyncNotifier<List<Account>> {
  @override
  Future<List<Account>> build() async {
    final repository = ref.watch(accountRepositoryProvider);
    return await repository.getAll();
  }

  Future<void> addAccount(Account account) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(accountRepositoryProvider);
      await repository.create(account);
      return await repository.getAll();
    });
  }

  Future<void> updateAccount(Account account) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(accountRepositoryProvider);
      await repository.update(account);
      return await repository.getAll();
    });
  }

  Future<void> deleteAccount(String id) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(accountRepositoryProvider);
      final transactionRepo = ref.read(transactionRepositoryProvider);
      
      // Delete associated transactions first
      await transactionRepo.deleteByAccountId(id);
      
      // Delete the account
      await repository.delete(id);
      
      // Invalidate the transactions provider to update the UI
      ref.invalidate(transactionsProvider);
      
      return await repository.getAll();
    });
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(accountRepositoryProvider);
      return await repository.getAll();
    });
  }
}
