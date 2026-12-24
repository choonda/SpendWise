import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/account.dart';
import '../../../core/models/transaction.dart';
import '../../../core/providers/exchange_rates_provider.dart';
import '../../../core/utils/currency_converter.dart';
import '../../shared/ui/dashboard_screen.dart';
import '../providers/accounts_provider.dart';
import '../providers/asset_overview_provider.dart';
import '../../ledger/providers/transactions_provider.dart';
import 'add_edit_account_screen.dart';
import 'account_details_screen.dart';
import '../../shared/ui/bounce_button.dart';

class AccountOverviewScreen extends ConsumerWidget {
  const AccountOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountsProvider);
    final totalBalanceAsync = ref.watch(assetOverviewProvider);
    final transactionsAsync = ref.watch(transactionsProvider);
    final ratesAsync = ref.watch(exchangeRatesProvider);
    final ratesState = ratesAsync.value ?? ExchangeRatesState.fallback;
    final isBalanceVisible = ref.watch(balanceVisibilityProvider);
    final isMonthSelected = ref.watch(periodToggleProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6), // Matches light grey background in screenshots
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.read(exchangeRatesProvider.notifier).refreshRates(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Section
                      _buildHeader(context, ref, accountsAsync, ratesAsync.isLoading),
                      const SizedBox(height: 20),

                      // Total Balance Card (Synced with Dashboard)
                      totalBalanceAsync.when(
                        data: (total) {
                          return transactionsAsync.when(
                            data: (txs) => _buildBalanceCard(ref, total, txs, ratesState, isBalanceVisible, isMonthSelected),
                            loading: () => _buildBalanceCard(ref, total, [], ratesState, isBalanceVisible, isMonthSelected),
                            error: (_, _) => _buildBalanceCard(ref, total, [], ratesState, isBalanceVisible, isMonthSelected),
                          );
                        },
                        loading: () => _buildBalanceCard(ref, Decimal.zero, [], ratesState, isBalanceVisible, isMonthSelected, isLoading: true),
                        error: (err, _) => _buildBalanceCard(ref, Decimal.zero, [], ratesState, isBalanceVisible, isMonthSelected),
                      ),
                      const SizedBox(height: 24),

                      // List of accounts grouped by type
                      accountsAsync.when(
                        data: (accounts) => _buildAccountsList(context, accounts, ratesState, isBalanceVisible),
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24.0),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (err, _) => Center(child: Text('Error: $err')),
                      ),
                      const SizedBox(height: 80), // Padding for floating bottom bar
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Account>> accountsAsync,
    bool isRefreshingRates,
  ) {
    final count = accountsAsync.when(
      data: (list) => list.length,
      loading: () => 0,
      error: (_, _) => 0,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Accounts',
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$count accounts',
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: const Color(0xFF6B7280),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        // Refresh Rates + Add Account Buttons
        Row(
          children: [
            BounceButton(
              onTap: () async {
                await ref.read(exchangeRatesProvider.notifier).refreshRates();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Exchange rates updated', style: GoogleFonts.outfit()),
                    backgroundColor: const Color(0xFF1968C3),
                    duration: const Duration(seconds: 2),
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
                child: isRefreshingRates
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1968C3)),
                      )
                    : const Icon(
                        Icons.currency_exchange_rounded,
                        color: Color(0xFF1968C3),
                        size: 20,
                      ),
              ),
            ),
            const SizedBox(width: 10),
            BounceButton(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddEditAccountScreen(),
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
                child: const Icon(
                  Icons.add,
                  color: Color(0xFF374151),
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBalanceCard(
    WidgetRef ref,
    Decimal totalBalance,
    List<Transaction> txs,
    ExchangeRatesState ratesState,
    bool isVisible,
    bool isMonthSelected, {
    bool isLoading = false,
  }) {
    // Calculate Monthly Income / Expenses dynamically from transactions (converted to MYR)
    final now = DateTime.now();
    Decimal monthlyIncome = Decimal.zero;
    Decimal monthlyExpense = Decimal.zero;

    for (var tx in txs) {
      final isSameMonthYear = tx.createdAt.year == now.year && tx.createdAt.month == now.month;
      final isSameYear = tx.createdAt.year == now.year;
      final matchPeriod = isMonthSelected ? isSameMonthYear : isSameYear;

      if (matchPeriod) {
        final amountInMYR = ratesState.toMYR(tx.amount, tx.currency);
        if (tx.type == TransactionType.income) {
          monthlyIncome += amountInMYR;
        } else if (tx.type == TransactionType.expense) {
          monthlyExpense += amountInMYR;
        }
      }
    }

    final displayBalance = isVisible ? 'RM ${CurrencyConverter.format(totalBalance)}' : 'RM ••••••';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1F1F23), // Dark matte grey
            Color(0xFF0F0F11), // Almost black
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Total Balance header row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.wallet,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Total Balance',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              // Period Toggle (Month / Year)
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => ref.read(periodToggleProvider.notifier).set(true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isMonthSelected ? Colors.white.withValues(alpha: 0.15) : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Month',
                          style: GoogleFonts.outfit(
                            color: isMonthSelected ? Colors.white : Colors.white.withValues(alpha: 0.5),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => ref.read(periodToggleProvider.notifier).set(false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: !isMonthSelected ? Colors.white.withValues(alpha: 0.15) : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Year',
                          style: GoogleFonts.outfit(
                            color: !isMonthSelected ? Colors.white : Colors.white.withValues(alpha: 0.5),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Balance Amount Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: isLoading
                    ? const SizedBox(
                        height: 38,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          ),
                        ),
                      )
                    : Text(
                        displayBalance,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
              ),
              IconButton(
                icon: Icon(
                  isVisible ? Icons.visibility : Icons.visibility_off,
                  color: Colors.white.withValues(alpha: 0.6),
                  size: 22,
                ),
                onPressed: () => ref.read(balanceVisibilityProvider.notifier).toggle(),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Divider
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.1),
          ),
          const SizedBox(height: 18),

          // Income / Expenses Row
          Row(
            children: [
              // Income Column
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFF132D24),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_downward,
                        color: Color(0xFF10B981),
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Income',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '+RM ${CurrencyConverter.format(monthlyIncome)}',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Vertical divider
              Container(
                width: 1,
                height: 36,
                color: Colors.white.withValues(alpha: 0.1),
              ),
              const SizedBox(width: 16),

              // Expenses Column
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_upward,
                        color: Color(0xFFF59E0B), // Expense yellow
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Expenses',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '-RM ${CurrencyConverter.format(monthlyExpense)}',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccountsList(
    BuildContext context,
    List<Account> accounts,
    ExchangeRatesState ratesState,
    bool isBalanceVisible,
  ) {
    if (accounts.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Icon(Icons.account_balance, color: Colors.grey.shade300, size: 48),
            const SizedBox(height: 12),
            Text(
              'No accounts created yet',
              style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 14),
            ),
          ],
        ),
      );
    }

    // Group accounts by type.
    final Map<AccountType, List<Account>> grouped = {};
    for (var acc in accounts) {
      grouped.putIfAbsent(acc.type, () => []).add(acc);
    }

    return Column(
      children: grouped.entries.map((entry) {
        final type = entry.key;
        final list = entry.value;

        // Group total balance converted to MYR
        Decimal typeTotalInMYR = Decimal.zero;
        for (var acc in list) {
          typeTotalInMYR += ratesState.toMYR(acc.balance, acc.currency);
        }

        final groupLabel = _getGroupLabel(type);

        return Padding(
          padding: const EdgeInsets.only(bottom: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Group Header (converted to RM)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    groupLabel,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                  Text(
                    isBalanceVisible ? 'RM ${CurrencyConverter.format(typeTotalInMYR)}' : 'RM ••••••',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1968C3),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // White card list container for accounts of this type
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
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (context, index) => Divider(
                    color: Colors.grey.shade100,
                    height: 1,
                    indent: 72,
                  ),
                  itemBuilder: (context, index) {
                    final acc = list[index];
                    final accColor = _getAccountColor(acc.type);
                    final accIcon = _getAccountIcon(acc.type);
                    final isForeign = acc.currency.toUpperCase() != 'MYR';
                    final convertedMYR = isForeign ? ratesState.toMYR(acc.balance, acc.currency) : null;

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                      leading: Container(
                        height: 44,
                        width: 44,
                        decoration: BoxDecoration(
                          color: accColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          accIcon,
                          color: accColor,
                          size: 22,
                        ),
                      ),
                      title: Text(
                        acc.name,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            isBalanceVisible
                                ? CurrencyConverter.formatWithSymbol(acc.balance, acc.currency)
                                : '${CurrencyConverter.symbol(acc.currency)} ••••••',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                              color: isBalanceVisible && acc.balance < Decimal.zero
                                  ? const Color(0xFFEF4444)
                                  : const Color(0xFF1F2937),
                            ),
                          ),
                          if (isBalanceVisible && convertedMYR != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              '≈ RM ${CurrencyConverter.format(convertedMYR)}',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF9CA3AF),
                              ),
                            ),
                          ],
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AccountDetailsScreen(
                              accountId: acc.id,
                              fallbackAccount: acc,
                            ),
                          ),
                        );
                      },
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

  String _getGroupLabel(AccountType type) {
    switch (type) {
      case AccountType.cash:
        return 'Cash';
      case AccountType.bank:
        return 'Bank';
      case AccountType.creditCard:
        return 'Credit Card';
      case AccountType.eWallet:
        return 'E-Wallet';
      case AccountType.savings:
        return 'Savings';
      case AccountType.investment:
        return 'Investment';
    }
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
        return const Color(0xFF1968C3); // Primary theme blue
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
}
