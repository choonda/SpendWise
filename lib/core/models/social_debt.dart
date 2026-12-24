import 'package:decimal/decimal.dart';

class BillSplit {
  final String id;
  final Decimal totalAmount;
  final String description;
  final DateTime createdAt;

  BillSplit({
    required this.id,
    required this.totalAmount,
    required this.description,
    required this.createdAt,
  });

  factory BillSplit.fromJson(Map<String, dynamic> json) {
    return BillSplit(
      id: json['id'] as String,
      totalAmount: Decimal.parse(json['total_amount'] as String),
      description: json['description'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'total_amount': totalAmount.toString(),
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class Debtor {
  final String id;
  final String billSplitId;
  final String name;
  final Decimal amount;
  final bool isPaid;

  Debtor({
    required this.id,
    required this.billSplitId,
    required this.name,
    required this.amount,
    this.isPaid = false,
  });

  factory Debtor.fromJson(Map<String, dynamic> json) {
    return Debtor(
      id: json['id'] as String,
      billSplitId: json['bill_split_id'] as String,
      name: json['name'] as String,
      amount: Decimal.parse(json['amount'] as String),
      isPaid: (json['is_paid'] is bool)
          ? json['is_paid'] as bool
          : (json['is_paid'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bill_split_id': billSplitId,
      'name': name,
      'amount': amount.toString(),
      'is_paid': isPaid ? 1 : 0,
    };
  }

  Debtor copyWith({
    String? id,
    String? billSplitId,
    String? name,
    Decimal? amount,
    bool? isPaid,
  }) {
    return Debtor(
      id: id ?? this.id,
      billSplitId: billSplitId ?? this.billSplitId,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      isPaid: isPaid ?? this.isPaid,
    );
  }
}
