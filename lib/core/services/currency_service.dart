import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:decimal/decimal.dart';

class CurrencyService {
  static const String _baseUrl = 'api.frankfurter.app';

  /// Fetches the latest exchange rate from [fromCurrency] to [toCurrency].
  /// Returns null if the request fails.
  Future<Decimal?> getLatestRate(String fromCurrency, {String toCurrency = 'MYR'}) async {
    if (fromCurrency == toCurrency) return Decimal.one;
    
    try {
      final uri = Uri.https(_baseUrl, '/latest', {
        'from': fromCurrency,
        'to': toCurrency,
      });

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final rate = data['rates'][toCurrency];
        return Decimal.parse(rate.toString());
      }
    } catch (e) {
      // Log error
    }
    return null;
  }
}
