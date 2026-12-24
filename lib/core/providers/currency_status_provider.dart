import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/exchange_rate_repository.dart';

final isOfflineRatesProvider = FutureProvider<bool>((ref) async {
  final repository = ref.watch(exchangeRateRepositoryProvider);
  return await repository.hasOldRates();
});
