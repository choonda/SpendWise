import 'package:decimal/decimal.dart';

class FixedDeposit {
  final String id;
  final String accountId;
  final Decimal amount;
  final DateTime startDate;
  final DateTime expiryDate;
  final Decimal interestRate;
  final bool isNotified;

  FixedDeposit({
    required this.id,
    required this.accountId,
    required this.amount,
    required this.startDate,
    required this.expiryDate,
    required this.interestRate,
    this.isNotified = false,
  });

  factory FixedDeposit.fromJson(Map<String, dynamic> json) {
    return FixedDeposit(
      id: json['id'] as String,
      accountId: json['account_id'] as String,
      amount: Decimal.parse(json['amount'] as String),
      startDate: DateTime.parse(json['start_date'] as String),
      expiryDate: DateTime.parse(json['expiry_date'] as String),
      interestRate: Decimal.parse(json['interest_rate'] as String),
      isNotified: (json['is_notified'] is bool) 
          ? json['is_notified'] as bool 
          : (json['is_notified'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'account_id': accountId,
      'amount': amount.toString(),
      'start_date': startDate.toIso8601String(),
      'expiry_date': expiryDate.toIso8601String(),
      'interest_rate': interestRate.toString(),
      'is_notified': isNotified ? 1 : 0,
    };
  }

  FixedDeposit copyWith({
    String? id,
    String? accountId,
    Decimal? amount,
    DateTime? startDate,
    DateTime? expiryDate,
    Decimal? interestRate,
    bool? isNotified,
  }) {
    return FixedDeposit(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      amount: amount ?? this.amount,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      interestRate: interestRate ?? this.interestRate,
      isNotified: isNotified ?? this.isNotified,
    );
  }
}
