import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../accounts/providers/accounts_provider.dart';
import '../../../core/repositories/exchange_rate_repository.dart';

final assetDistributionProvider = FutureProvider<Map<String, Decimal>>((ref) async {
  final accounts = await ref.watch(accountsProvider.future);
  final exchangeRateRepo = ref.watch(exchangeRateRepositoryProvider);

  final map = <String, Decimal>{};
  for (var account in accounts) {
    final rate = await exchangeRateRepo.getRate(account.currency);
    final amountInMYR = account.balance * rate;
    // Distribution by account type
    final typeName = account.type.name.toUpperCase();
    map[typeName] = (map[typeName] ?? Decimal.zero) + amountInMYR;
  }
  return map;
});
