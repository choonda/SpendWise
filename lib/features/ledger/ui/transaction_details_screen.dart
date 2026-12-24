import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/transaction.dart';
import '../../../core/models/account.dart';
import '../../../core/utils/currency_converter.dart';
import '../../accounts/providers/accounts_provider.dart';
import '../providers/transactions_provider.dart';
import '../providers/categories_provider.dart';
import 'quick_log_screen.dart';

class TransactionDetailsScreen extends ConsumerWidget {
  final Transaction transaction;

  const TransactionDetailsScreen({
    super.key,
    required this.transaction,
  });

  String _formatFullDate(DateTime date) {
    // Better dynamically:
    final List<String> monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final List<String> weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    
    final monthStr = monthNames[date.month - 1];
    final weekdayStr = weekdays[date.weekday - 1];
    final timeStr = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    
    return '$monthStr ${date.day}, ${date.year} ($weekdayStr), $timeStr';
  }

  void _showDeleteConfirm(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            'Delete Transaction',
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Are you sure you want to delete this transaction? This action cannot be undone.',
            style: GoogleFonts.outfit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: GoogleFonts.outfit(color: Colors.grey.shade600),
              ),
            ),
            TextButton(
              onPressed: () {
                final deletedTx = transaction;
                final txNotifier = ref.read(transactionsProvider.notifier);
                final messenger = ScaffoldMessenger.of(context);
                HapticFeedback.mediumImpact();
                txNotifier.deleteTransaction(deletedTx.id);
                // Pop the dialog
                Navigator.pop(context);
                // Pop the details screen
                Navigator.pop(context);
                messenger.hideCurrentSnackBar();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Transaction deleted', style: GoogleFonts.outfit()),
                    duration: const Duration(seconds: 4),
                    action: SnackBarAction(
                      label: 'UNDO',
                      textColor: const Color(0xFF60A5FA),
                      onPressed: () {
                        txNotifier.addTransaction(deletedTx);
                      },
                    ),
                  ),
                );
              },
              child: Text(
                'Delete',
                style: GoogleFonts.outfit(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final accounts = ref.watch(accountsProvider).value ?? [];
    
    // Find account name(s)
    final account = accounts.firstWhere(
      (a) => a.id == transaction.accountId,
      orElse: () => Account(
        id: '',
        name: 'Unknown',
        type: AccountType.cash,
        balance: Decimal.zero,
      ),
    );
    final accountName = account.name;

    Account? toAccount;
    if (transaction.type == TransactionType.transfer && transaction.toAccountId != null) {
      toAccount = accounts.firstWhere(
        (a) => a.id == transaction.toAccountId,
        orElse: () => Account(
          id: '',
          name: 'Unknown',
          type: AccountType.cash,
          balance: Decimal.zero,
        ),
      );
    }
    final toAccountName = toAccount?.name;
    final toCurrency = toAccount?.currency ?? transaction.currency;
    final hasSeparateReceiveAmount = transaction.type == TransactionType.transfer &&
        transaction.toAmount != null &&
        (transaction.toAmount != transaction.amount ||
            toCurrency.toUpperCase() != transaction.currency.toUpperCase());

    // Find category details
    Color categoryColor = const Color(0xFF6B7280);
    IconData categoryIcon = Icons.payment_rounded;
    try {
      final cat = categories.firstWhere(
        (c) => c.name.toLowerCase() == transaction.category.toLowerCase()
      );
      categoryColor = cat.foregroundColor;
      categoryIcon = cat.icon;
    } catch (_) {}

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F4F6),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Color(0xFF1F2937), size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Transaction Details',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: const Color(0xFF1F2937),
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: 24, bottom: 24),
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Icon
                      Container(
                        height: 80,
                        width: 80,
                        decoration: BoxDecoration(
                          color: categoryColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          categoryIcon,
                          color: categoryColor,
                          size: 36,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Category Pill
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: categoryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          transaction.category,
                          style: GoogleFonts.outfit(
                            color: categoryColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Dashed separator
                      const DashedDivider(height: 1, color: Color(0xFFE5E7EB)),
                      const SizedBox(height: 24),
                      // Details rows
                      _buildDetailRow(
                        hasSeparateReceiveAmount ? 'Sent Amount' : 'Amount',
                        transaction.type == TransactionType.transfer
                            ? CurrencyConverter.formatWithSymbol(transaction.amount, transaction.currency)
                            : '${transaction.type == TransactionType.income ? '+' : '-'}${CurrencyConverter.formatWithSymbol(transaction.amount, transaction.currency)}',
                        isAmount: true,
                        isIncome: transaction.type == TransactionType.income,
                        isTransfer: transaction.type == TransactionType.transfer,
                      ),
                      if (hasSeparateReceiveAmount) ...[
                        const SizedBox(height: 18),
                        _buildDetailRow(
                          'Received Amount',
                          CurrencyConverter.formatWithSymbol(transaction.toAmount!, toCurrency),
                          isAmount: true,
                          isIncome: true,
                        ),
                      ],
                      const SizedBox(height: 18),
                      _buildDetailRow(
                        'Type',
                        transaction.type == TransactionType.income ? 'Income' : transaction.type == TransactionType.expense ? 'Expense' : 'Transfer',
                        isType: true,
                        type: transaction.type,
                      ),
                      const SizedBox(height: 18),
                      if (toAccountName != null) ...[
                        _buildDetailRow('From Account', accountName),
                        const SizedBox(height: 18),
                        _buildDetailRow('To Account', toAccountName),
                      ] else
                        _buildDetailRow('Account', accountName),
                      const SizedBox(height: 18),
                      _buildDetailRow('Date', _formatFullDate(transaction.createdAt)),
                      if (transaction.note != null && transaction.note!.trim().isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _buildDetailRow('Note', transaction.note!.trim()),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Floating circular buttons row
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Edit Button
                GestureDetector(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => QuickLogScreen(transactionToEdit: transaction),
                      ),
                    );
                  },
                  child: Container(
                    height: 56,
                    width: 56,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      color: Color(0xFFF59E0B),
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                // Delete Button
                GestureDetector(
                  onTap: () => _showDeleteConfirm(context, ref),
                  child: Container(
                    height: 56,
                    width: 56,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFEF4444),
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool isAmount = false,
    bool isIncome = false,
    bool isTransfer = false,
    bool isType = false,
    TransactionType? type,
  }) {
    Widget valueWidget;
    if (isAmount) {
      valueWidget = Text(
        value,
        style: GoogleFonts.outfit(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: isTransfer
              ? const Color(0xFF1968C3)
              : (isIncome ? const Color(0xFF05B37D) : const Color(0xFFEF4444)),
        ),
      );
    } else if (isType && type != null) {
      final typeColor = type == TransactionType.income
          ? const Color(0xFF05B37D)
          : type == TransactionType.expense
              ? const Color(0xFFEF4444)
              : const Color(0xFF1968C3);
      final labelText = type == TransactionType.income
          ? 'Income'
          : type == TransactionType.expense
              ? 'Expense'
              : 'Transfer';
      valueWidget = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: typeColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          labelText,
          style: GoogleFonts.outfit(
            color: typeColor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    } else {
      valueWidget = Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: GoogleFonts.outfit(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F2937),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getIconForLabel(label),
              size: 18,
              color: const Color(0xFF9CA3AF),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: const Color(0xFF9CA3AF),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        const SizedBox(width: 16),
        valueWidget,
      ],
    );
  }

  IconData _getIconForLabel(String label) {
    switch (label.toLowerCase()) {
      case 'amount':
      case 'sent amount':
      case 'received amount':
        return Icons.attach_money_rounded;
      case 'type':
        return Icons.category_rounded;
      case 'account':
      case 'from account':
        return Icons.credit_card_rounded;
      case 'to account':
        return Icons.swap_horiz_rounded;
      case 'date':
        return Icons.calendar_today_rounded;
      case 'note':
        return Icons.notes_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }
}

class DashedDivider extends StatelessWidget {
  final double height;
  final Color color;
  final double dashWidth;
  final double dashGap;

  const DashedDivider({
    super.key,
    this.height = 1,
    this.color = const Color(0xFFE5E7EB),
    this.dashWidth = 6,
    this.dashGap = 4,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final boxWidth = constraints.constrainWidth();
        final dashCount = (boxWidth / (dashWidth + dashGap)).floor();
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: Axis.horizontal,
          children: List.generate(dashCount, (_) {
            return SizedBox(
              width: dashWidth,
              height: height,
              child: DecoratedBox(
                decoration: BoxDecoration(color: color),
              ),
            );
          }),
        );
      },
    );
  }
}
