import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/exchange_rate_repository.dart';

class ExchangeRatesState {
  final Map<String, Decimal> ratesToMYR;
  final DateTime? lastUpdated;

  const ExchangeRatesState({
    required this.ratesToMYR,
    this.lastUpdated,
  });

  static final ExchangeRatesState fallback = ExchangeRatesState(
    ratesToMYR: {
      'MYR': Decimal.one,
      'USD': Decimal.parse('4.40'),
      'SGD': Decimal.parse('3.25'),
    },
  );

  Decimal rateToMYR(String currencyCode) {
    final code = currencyCode.toUpperCase();
    if (code == 'MYR') return Decimal.one;
    return ratesToMYR[code] ?? Decimal.one;
  }

  Decimal toMYR(Decimal amount, String currencyCode) {
    return amount * rateToMYR(currencyCode);
  }

  /// Converts [amount] from [fromCurrency] to [toCurrency] rounded to 2 decimal places.
  Decimal convert(Decimal amount, String fromCurrency, String toCurrency) {
    final from = fromCurrency.toUpperCase();
    final to = toCurrency.toUpperCase();
    if (from == to) return amount;
    final inMYR = toMYR(amount, from);
    final targetRate = rateToMYR(to);
    if (targetRate == Decimal.zero) return amount;
    return (inMYR / targetRate).toDecimal(scaleOnInfinitePrecision: 2);
  }
}

class ExchangeRatesNotifier extends AsyncNotifier<ExchangeRatesState> {
  @override
  Future<ExchangeRatesState> build() async {
    final repo = ref.watch(exchangeRateRepositoryProvider);
    final rates = await repo.getAllRates();
    final lastUpdated = await repo.getLastUpdated();
    return ExchangeRatesState(ratesToMYR: rates, lastUpdated: lastUpdated);
  }

  Future<void> refreshRates() async {
    final repo = ref.read(exchangeRateRepositoryProvider);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final rates = await repo.getAllRates(forceRefresh: true);
      final lastUpdated = await repo.getLastUpdated();
      return ExchangeRatesState(ratesToMYR: rates, lastUpdated: lastUpdated);
    });
  }
}

final exchangeRatesProvider =
    AsyncNotifierProvider<ExchangeRatesNotifier, ExchangeRatesState>(
  ExchangeRatesNotifier.new,
);
