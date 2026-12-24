import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/account.dart';
import '../../../core/models/transaction.dart';
import '../../../core/providers/exchange_rates_provider.dart';
import '../../../core/utils/currency_converter.dart';
import '../../accounts/providers/accounts_provider.dart';
import '../../ledger/providers/categories_provider.dart';
import '../../ledger/providers/transactions_provider.dart';
import '../../ledger/ui/transaction_details_screen.dart';

class CategoryTransactionsSheet extends ConsumerWidget {
  final String category;
  final TransactionType breakdownType;
  final int month;
  final int year;

  const CategoryTransactionsSheet({
    super.key,
    required this.category,
    required this.breakdownType,
    required this.month,
    required this.year,
  });

  String _formatMonthYear(int m, int y) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[m - 1]} $y';
  }

  String _formatTxDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final txDate = DateTime(date.year, date.month, date.day);

    final timeStr =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    if (txDate == today) {
      return 'Today, $timeStr';
    } else if (txDate == yesterday) {
      return 'Yesterday, $timeStr';
    } else {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${date.day} ${months[date.month - 1]}, $timeStr';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionsProvider);
    final accountsAsync = ref.watch(accountsProvider);
    final categories = ref.watch(categoriesProvider);
    final ratesState = ref.watch(exchangeRatesProvider).value ?? ExchangeRatesState.fallback;

    final isExpense = breakdownType == TransactionType.expense;

    CategoryItem? catItem;
    try {
      catItem = categories.firstWhere(
        (c) => c.name.toLowerCase() == category.toLowerCase(),
      );
    } catch (_) {}

    final categoryColor = catItem?.foregroundColor ?? const Color(0xFF6B7280);
    final categoryIcon = catItem?.icon ?? Icons.category_rounded;

    final allTransactions = transactionsAsync.value ?? [];
    final matchingTxs = allTransactions.where((tx) =>
      tx.type == breakdownType &&
      tx.category.toLowerCase() == category.toLowerCase() &&
      tx.createdAt.month == month &&
      tx.createdAt.year == year
    ).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    Decimal totalAmount = Decimal.zero;
    for (var tx in matchingTxs) {
      totalAmount += ratesState.toMYR(tx.amount, tx.currency);
    }

    final accounts = accountsAsync.value ?? [];

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Container(
          height: MediaQuery.of(context).size.height * 0.65,
          margin: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(36),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top drag indicator
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Category Header
              Row(
                children: [
                  Container(
                    height: 48,
                    width: 48,
                    decoration: BoxDecoration(
                      color: categoryColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(categoryIcon, color: categoryColor, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category,
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1F2937),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_formatMonthYear(month, year)} • ${matchingTxs.length} ${matchingTxs.length == 1 ? 'transaction' : 'transactions'}',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: const Color(0xFF6B7280),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${isExpense ? '-' : '+'}RM ${CurrencyConverter.format(totalAmount)}',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isExpense ? const Color(0xFFD97706) : const Color(0xFF10B981),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Transaction List
              if (matchingTxs.isNotEmpty)
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: matchingTxs.length,
                      separatorBuilder: (context, index) => Divider(
                        color: Colors.grey.shade100,
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                      ),
                      itemBuilder: (context, index) {
                        final tx = matchingTxs[index];
                        final accountName = accounts.firstWhere(
                          (a) => a.id == tx.accountId,
                          orElse: () => Account(id: '', name: 'Cash', type: AccountType.cash, balance: Decimal.zero),
                        ).name;

                        final noteText = (tx.note != null && tx.note!.trim().isNotEmpty)
                            ? tx.note!.trim()
                            : accountName;

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                          title: Text(
                            noteText,
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: const Color(0xFF1F2937),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            (tx.note != null && tx.note!.trim().isNotEmpty)
                                ? '$accountName • ${_formatTxDate(tx.createdAt)}'
                                : _formatTxDate(tx.createdAt),
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: const Color(0xFF9CA3AF),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${isExpense ? '-' : '+'}${CurrencyConverter.formatWithSymbol(tx.amount, tx.currency)}',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: isExpense ? const Color(0xFFD97706) : const Color(0xFF10B981),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: Color(0xFF9CA3AF),
                              ),
                            ],
                          ),
                          onTap: () {
                            Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute(
                                builder: (context) => TransactionDetailsScreen(transaction: tx),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                )
              else
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long, color: Colors.grey.shade300, size: 44),
                        const SizedBox(height: 8),
                        Text(
                          'No transactions for this category',
                          style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
