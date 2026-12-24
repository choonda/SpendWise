import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'accounts_provider.dart';
import '../../../core/providers/exchange_rates_provider.dart';

final assetOverviewProvider = FutureProvider<Decimal>((ref) async {
  final accounts = await ref.watch(accountsProvider.future);
  final ratesState = await ref.watch(exchangeRatesProvider.future);

  Decimal total = Decimal.zero;
  for (var account in accounts) {
    if (account.includeInTotal) {
      total += ratesState.toMYR(account.balance, account.currency);
    }
  }
  return total;
});
