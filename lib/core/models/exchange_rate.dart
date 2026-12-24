import 'package:decimal/decimal.dart';

class ExchangeRate {
  final String id;
  final String currencyCode;
  final Decimal rateToMYR;
  final DateTime updatedAt;

  ExchangeRate({
    required this.id,
    required this.currencyCode,
    required this.rateToMYR,
    required this.updatedAt,
  });

  factory ExchangeRate.fromJson(Map<String, dynamic> json) {
    return ExchangeRate(
      id: json['id'] as String,
      currencyCode: json['currency_code'] as String,
      rateToMYR: Decimal.parse(json['rate_to_myr'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'currency_code': currencyCode,
      'rate_to_myr': rateToMYR.toString(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
