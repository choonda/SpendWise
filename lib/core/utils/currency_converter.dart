import 'package:decimal/decimal.dart';

class CurrencyConverter {
  /// Converts an [amount] from one currency to another using the provided [rate].
  /// 
  /// The [scale] determines the number of decimal places in the result.
  /// For financial calculations, a higher scale (e.g., 4 or 8) is often used internally,
  /// while display values are usually scaled to 2.
  static Decimal convert(Decimal amount, Decimal rate, {int scale = 4}) {
    final result = amount * rate;
    return Decimal.parse(result.toStringAsFixed(scale));
  }

  /// Parses a string [value] to [Decimal]. Returns [Decimal.zero] if parsing fails.
  static Decimal parse(String value) {
    try {
      return Decimal.parse(value);
    } catch (_) {
      return Decimal.zero;
    }
  }

  /// Returns the display symbol/prefix for a currency code.
  static String symbol(String currencyCode) {
    switch (currencyCode.toUpperCase()) {
      case 'MYR':
        return 'RM';
      default:
        return currencyCode.toUpperCase();
    }
  }

  /// Formats a [Decimal] to a fixed-point string representation with [fractionDigits].
  static String format(Decimal value, {int fractionDigits = 2}) {
    return value.toStringAsFixed(fractionDigits);
  }

  /// Formats a [Decimal] prefixed with its currency symbol (e.g. `RM 100.00`, `USD 25.00`).
  static String formatWithSymbol(Decimal value, String currencyCode, {int fractionDigits = 2}) {
    return '${symbol(currencyCode)} ${format(value, fractionDigits: fractionDigits)}';
  }
}
