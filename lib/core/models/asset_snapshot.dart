import 'package:decimal/decimal.dart';

class AssetSnapshot {
  final String id;
  final String accountId;
  final Decimal amountRaw;
  final String currency;
  final Decimal amountInMYR;
  final DateTime createdAt;

  AssetSnapshot({
    required this.id,
    required this.accountId,
    required this.amountRaw,
    required this.currency,
    required this.amountInMYR,
    required this.createdAt,
  });

  factory AssetSnapshot.fromJson(Map<String, dynamic> json) {
    return AssetSnapshot(
      id: json['id'] as String,
      accountId: json['account_id'] as String,
      amountRaw: Decimal.parse(json['amount_raw'] as String),
      currency: json['currency'] as String,
      amountInMYR: Decimal.parse(json['amount_in_myr'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'account_id': accountId,
      'amount_raw': amountRaw.toString(),
      'currency': currency,
      'amount_in_myr': amountInMYR.toString(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}
