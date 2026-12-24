import 'package:decimal/decimal.dart';

enum AccountType { cash, bank, creditCard, eWallet, savings, investment }

class Account {
  final String id;
  final String name;
  final AccountType type;
  final Decimal balance;
  final String currency;
  final bool includeInTotal;

  Account({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.currency = 'MYR',
    this.includeInTotal = true,
  });

  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      id: json['id'] as String,
      name: json['name'] as String,
      type: _parseAccountType(json['type'] as String),
      balance: Decimal.parse(json['balance'] as String),
      currency: json['currency'] as String? ?? 'MYR',
      includeInTotal: json['include_in_total'] == null ? true : (json['include_in_total'] == 1 || json['include_in_total'] == true),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.name.toUpperCase(),
      'balance': balance.toString(),
      'currency': currency,
      'include_in_total': includeInTotal ? 1 : 0,
    };
  }

  static AccountType _parseAccountType(String type) {
    switch (type.toUpperCase()) {
      case 'CASH':
        return AccountType.cash;
      case 'BANK':
        return AccountType.bank;
      case 'CREDIT_CARD':
      case 'CREDITCARD':
        return AccountType.creditCard;
      case 'EWALLET':
      case 'E_WALLET':
        return AccountType.eWallet;
      case 'SAVINGS':
        return AccountType.savings;
      case 'INVESTMENT':
      case 'TRADING':
        return AccountType.investment;
      default:
        return AccountType.bank;
    }
  }

  Account copyWith({
    String? id,
    String? name,
    AccountType? type,
    Decimal? balance,
    String? currency,
    bool? includeInTotal,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      currency: currency ?? this.currency,
      includeInTotal: includeInTotal ?? this.includeInTotal,
    );
  }
}
