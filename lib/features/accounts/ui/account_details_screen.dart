import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/account.dart';
import '../../../core/models/transaction.dart';
import '../../../core/providers/exchange_rates_provider.dart';
import '../../../core/utils/currency_converter.dart';
import '../../ledger/providers/categories_provider.dart';
import '../../ledger/providers/transactions_provider.dart';
import '../../ledger/ui/transaction_details_screen.dart';
import '../providers/accounts_provider.dart';
import 'add_edit_account_screen.dart';
import '../../shared/ui/bounce_button.dart';

class AccountDetailsScreen extends ConsumerStatefulWidget {
  final String accountId;
  final Account fallbackAccount; // Fallback in case account state is temporarily null during deletions

  const AccountDetailsScreen({
    super.key,
    required this.accountId,
    required this.fallbackAccount,
  });

  @override
  ConsumerState<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends ConsumerState<AccountDetailsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _activeFilter = 'All'; // 'All', 'Income', 'Expense'

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _getAccountIcon(AccountType type) {
    switch (type) {
      case AccountType.cash:
        return Icons.wallet_rounded;
      case AccountType.bank:
        return Icons.account_balance_rounded;
      case AccountType.creditCard:
        return Icons.credit_card_rounded;
      case AccountType.eWallet:
        return Icons.phone_android_rounded;
      case AccountType.savings:
        return Icons.savings_rounded;
      case AccountType.investment:
        return Icons.show_chart_rounded;
    }
  }

  Color _getAccountColor(AccountType type) {
    switch (type) {
      case AccountType.cash:
        return const Color(0xFF05B37D); // Emerald Green
      case AccountType.bank:
        return const Color(0xFF1968C3); // Theme Blue
      case AccountType.creditCard:
        return const Color(0xFF8B5CF6); // Purple
      case AccountType.eWallet:
        return const Color(0xFFF59E0B); // Yellow/Amber
      case AccountType.savings:
        return const Color(0xFF06B6D4); // Cyan
      case AccountType.investment:
        return const Color(0xFF4F46E5); // Indigo
    }
  }

  void _confirmDelete(BuildContext context, Account account) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Delete Account',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to delete "${account.name}"?\nAll associated transactions will be deleted.',
          style: GoogleFonts.outfit(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(color: Colors.grey.shade600, fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: () {
              ref.read(accountsProvider.notifier).deleteAccount(account.id);
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close Account Details screen
            },
            child: Text(
              'Delete',
              style: GoogleFonts.outfit(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider);
    final accounts = accountsAsync.value ?? [];

    // Check if the account still exists once data is loaded
    final hasAccount = accounts.any((a) => a.id == widget.accountId);
    if (accountsAsync.hasValue && !hasAccount) {
      // Account was deleted (e.g., from Edit Account screen)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final account = accounts.firstWhere(
      (a) => a.id == widget.accountId,
      orElse: () => widget.fallbackAccount,
    );

    final transactionsAsync = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider);
    final ratesState = ref.watch(exchangeRatesProvider).value ?? ExchangeRatesState.fallback;
    final isForeign = account.currency.toUpperCase() != 'MYR';
    final convertedMYR = isForeign ? ratesState.toMYR(account.balance, account.currency) : null;

    final accountIcon = _getAccountIcon(account.type);
    final accountColor = _getAccountColor(account.type);
    final isNegative = account.balance < Decimal.zero;
    final primaryColor = const Color(0xFF1968C3);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Top Custom Header Row matching overview page layout
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Back Button
                        BounceButton(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            height: 44,
                            width: 44,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1F2937), size: 22),
                          ),
                        ),
                        // Edit & Delete Buttons
                        Row(
                          children: [
                            BounceButton(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AddEditAccountScreen(account: account),
                                  ),
                                );
                              },
                              child: Container(
                                height: 44,
                                width: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: const Icon(Icons.edit_outlined, size: 22, color: Color(0xFF374151)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            BounceButton(
                              onTap: () => _confirmDelete(context, account),
                              child: Container(
                                height: 44,
                                width: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: const Icon(Icons.delete_outline_rounded, size: 22, color: Color(0xFFEF4444)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Account Icon Circle
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: accountColor.withValues(alpha: 0.12),
                      child: Icon(
                        accountIcon,
                        color: accountColor,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Balance Display (Red if negative)
                    Text(
                      CurrencyConverter.formatWithSymbol(account.balance, account.currency),
                      style: GoogleFonts.outfit(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: isNegative ? const Color(0xFFEF4444) : const Color(0xFF1F2937),
                      ),
                    ),
                    if (convertedMYR != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '≈ RM ${CurrencyConverter.format(convertedMYR)}',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),

                    // Account Name
                    Text(
                      account.name,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: const Color(0xFF6B7280),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Search Input
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextFormField(
                        controller: _searchController,
                        style: GoogleFonts.outfit(fontSize: 14, color: const Color(0xFF1F2937)),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          prefixIcon: const Icon(Icons.search, color: Color(0xFF9CA3AF), size: 20),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, color: Color(0xFF9CA3AF), size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                  },
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          hintText: 'Search transactions...',
                          hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400, fontSize: 13),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Filter Segmented Pills
                    Row(
                      children: ['All', 'Income', 'Expense'].map((filter) {
                        final isActive = _activeFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _activeFilter = filter;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              decoration: BoxDecoration(
                                color: isActive ? primaryColor : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  if (!isActive)
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.02),
                                      blurRadius: 4,
                                    ),
                                ],
                              ),
                              child: Text(
                                filter,
                                style: GoogleFonts.outfit(
                                  color: isActive ? Colors.white : const Color(0xFF6B7280),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Filtered Transaction List
                    transactionsAsync.when(
                      data: (txs) => _buildTransactionsSection(context, txs, account, categories),
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.0),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (err, _) => Center(child: Text('Error loading transactions: $err')),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsSection(
    BuildContext context,
    List<Transaction> txs,
    Account account,
    List<CategoryItem> categories,
  ) {
    final accountId = account.id;
    final currencySymbol = CurrencyConverter.symbol(account.currency);
    // 1. Filter by Account (include incoming transfers targeting this account)
    var list = txs
        .where((tx) => tx.accountId == accountId || tx.toAccountId == accountId)
        .toList();

    // 2. Filter by Type (All / Income / Expense)
    if (_activeFilter == 'Income') {
      list = list.where((tx) => tx.type == TransactionType.income).toList();
    } else if (_activeFilter == 'Expense') {
      list = list.where((tx) => tx.type == TransactionType.expense).toList();
    }

    // 3. Filter by Search Query
    if (_searchQuery.isNotEmpty) {
      list = list.where((tx) {
        final catMatch = tx.category.toLowerCase().contains(_searchQuery);
        final noteMatch = tx.note?.toLowerCase().contains(_searchQuery) ?? false;
        final amountMatch = CurrencyConverter.format(tx.amount).contains(_searchQuery);
        return catMatch || noteMatch || amountMatch;
      }).toList();
    }

    if (list.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Icon(Icons.receipt_long, color: Colors.grey.shade300, size: 48),
            const SizedBox(height: 12),
            Text(
              'No transactions found',
              style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 13),
            ),
          ],
        ),
      );
    }

    // Sort by date descending
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // Grouping by calendar day (DateTime key prevents cross-year collisions)
    final Map<DateTime, List<Transaction>> groupedTxs = {};
    final Map<DateTime, Decimal> groupExpenses = {};

    String formatGroupDate(DateTime date) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final txDate = DateTime(date.year, date.month, date.day);

      if (txDate == today) {
        return 'Today';
      } else if (txDate == yesterday) {
        return 'Yesterday';
      } else {
        final months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
        ];
        if (date.year == now.year) {
          return '${date.day} ${months[date.month - 1]}';
        }
        return '${date.day} ${months[date.month - 1]} ${date.year}';
      }
    }

    for (var tx in list) {
      final dayKey = DateTime(tx.createdAt.year, tx.createdAt.month, tx.createdAt.day);
      groupedTxs.putIfAbsent(dayKey, () => []).add(tx);
      if (tx.type == TransactionType.expense) {
        groupExpenses[dayKey] = (groupExpenses[dayKey] ?? Decimal.zero) + tx.amount;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: groupedTxs.entries.map((entry) {
        final dateKey = formatGroupDate(entry.key);
        final groupList = entry.value;
        final totalExpense = groupExpenses[entry.key] ?? Decimal.zero;

        return Padding(
          padding: const EdgeInsets.only(bottom: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Subheader (Grouping)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    dateKey,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                  if (totalExpense > Decimal.zero)
                    Text(
                      '-$currencySymbol ${CurrencyConverter.format(totalExpense)}',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFD86A3E), // Burnt orange matches screenshot
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Transaction List Card Container
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: groupList.length,
                  itemBuilder: (context, index) {
                    final tx = groupList[index];
                    
                    Color categoryColor = const Color(0xFF6B7280);
                    IconData categoryIcon = Icons.payment_rounded;
                    try {
                      final cat = categories.firstWhere(
                        (c) => c.name.toLowerCase() == tx.category.toLowerCase()
                      );
                      categoryColor = cat.foregroundColor;
                      categoryIcon = cat.icon;
                    } catch (_) {}

                    final timeStr = '${tx.createdAt.hour.toString().padLeft(2, '0')}:${tx.createdAt.minute.toString().padLeft(2, '0')}';

                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TransactionDetailsScreen(transaction: tx),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                        child: Row(
                          children: [
                            // Category Icon Container
                            Container(
                              height: 44,
                              width: 44,
                              decoration: BoxDecoration(
                                color: categoryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                categoryIcon,
                                color: categoryColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),

                            // Details (Category & Optional Note)
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.category,
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      color: const Color(0xFF1F2937),
                                    ),
                                  ),
                                  if (tx.note != null && tx.note!.trim().isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      tx.note!.trim(),
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        color: const Color(0xFF9CA3AF),
                                        fontWeight: FontWeight.w400,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            // Amount & Time
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  () {
                                    final isIncomingTransfer =
                                        tx.type == TransactionType.transfer && tx.toAccountId == accountId;
                                    final displayAmount = isIncomingTransfer ? (tx.toAmount ?? tx.amount) : tx.amount;
                                    final sign = (tx.type == TransactionType.income || isIncomingTransfer) ? '+' : '-';
                                    return '$sign$currencySymbol ${CurrencyConverter.format(displayAmount)}';
                                  }(),
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: const Color(0xFF1F2937),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  timeStr,
                                  style: GoogleFonts.outfit(
                                    fontSize: 11,
                                    color: const Color(0xFF9CA3AF),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
