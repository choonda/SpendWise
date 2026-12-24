import 'package:decimal/decimal.dart';

enum TransactionType { expense, income, transfer }

class Transaction {
  final String id;
  final String accountId;
  final String? toAccountId;
  final TransactionType type;
  final String category;
  final Decimal amount;
  final Decimal? toAmount;
  final String currency;
  final String? note;
  final DateTime createdAt;
  final bool isSynced;

  Transaction({
    required this.id,
    required this.accountId,
    this.toAccountId,
    required this.type,
    required this.category,
    required this.amount,
    this.toAmount,
    this.currency = 'MYR',
    this.note,
    required this.createdAt,
    this.isSynced = false,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      accountId: json['account_id'] as String,
      toAccountId: json['to_account_id'] as String?,
      type: _parseTransactionType(json['type'] as String),
      category: json['category'] as String,
      amount: Decimal.parse(json['amount'] as String),
      toAmount: json['to_amount'] != null ? Decimal.parse(json['to_amount'] as String) : null,
      currency: json['currency'] as String? ?? 'MYR',
      note: json['note'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      isSynced: (json['is_synced'] is bool) 
          ? json['is_synced'] as bool 
          : (json['is_synced'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'account_id': accountId,
      'to_account_id': toAccountId,
      'type': type.name.toUpperCase(),
      'category': category,
      'amount': amount.toString(),
      'to_amount': toAmount?.toString(),
      'currency': currency,
      'note': note,
      'created_at': createdAt.toIso8601String(),
      'is_synced': isSynced ? 1 : 0,
    };
  }

  static TransactionType _parseTransactionType(String type) {
    switch (type.toUpperCase()) {
      case 'EXPENSE':
        return TransactionType.expense;
      case 'INCOME':
        return TransactionType.income;
      case 'TRANSFER':
        return TransactionType.transfer;
      default:
        return TransactionType.expense;
    }
  }

  Transaction copyWith({
    String? id,
    String? accountId,
    String? toAccountId,
    TransactionType? type,
    String? category,
    Decimal? amount,
    Decimal? toAmount,
    String? currency,
    String? note,
    DateTime? createdAt,
    bool? isSynced,
  }) {
    return Transaction(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      type: type ?? this.type,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      toAmount: toAmount ?? this.toAmount,
      currency: currency ?? this.currency,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
