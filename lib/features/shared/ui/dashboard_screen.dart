import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/models/transaction.dart';
import '../../../core/providers/exchange_rates_provider.dart';
import '../../../core/providers/shared_preferences_provider.dart';
import '../../../core/utils/currency_converter.dart';
import '../../accounts/providers/asset_overview_provider.dart';
import '../../ledger/providers/transactions_provider.dart';
import '../../ledger/providers/categories_provider.dart';
import '../../ledger/ui/transaction_details_screen.dart';
import '../../../core/providers/profile_provider.dart';
import 'settings_screen.dart';
import 'home_screen.dart';
import 'bounce_button.dart';

// Riverpod Notifiers to manage UI state (Riverpod 3 compatible)
class BalanceVisibilityNotifier extends Notifier<bool> {
  static const String _prefsKey = 'is_balance_visible';
  bool _hasUserToggled = false;

  @override
  bool build() {
    _hasUserToggled = false;
    final prefs = ref.watch(sharedPreferencesProvider);
    if (prefs != null) {
      return prefs.getBool(_prefsKey) ?? true;
    }
    _loadVisibility();
    return true;
  }

  Future<void> _loadVisibility() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_prefsKey);
      if (saved != null && !_hasUserToggled && ref.mounted) {
        state = saved;
      }
    } catch (_) {
      // Fallback to default visibility
    }
  }

  Future<void> toggle() async {
    _hasUserToggled = true;
    final next = !state;
    state = next;
    try {
      final prefs = ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, next);
    } catch (_) {
      // Ignore persistence errors
    }
  }
}

final balanceVisibilityProvider = NotifierProvider<BalanceVisibilityNotifier, bool>(BalanceVisibilityNotifier.new);

class PeriodToggleNotifier extends Notifier<bool> {
  @override
  bool build() => true;
  void set(bool val) => state = val;
}

final periodToggleProvider = NotifierProvider<PeriodToggleNotifier, bool>(PeriodToggleNotifier.new);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalBalanceAsync = ref.watch(assetOverviewProvider);
    final transactionsAsync = ref.watch(transactionsProvider);
    final ratesAsync = ref.watch(exchangeRatesProvider);
    final ratesState = ratesAsync.value ?? ExchangeRatesState.fallback;
    final isBalanceVisible = ref.watch(balanceVisibilityProvider);
    final isMonthSelected = ref.watch(periodToggleProvider);
    final categories = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6), // Matches light grey background in screenshots
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(exchangeRatesProvider.notifier).refreshRates(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Section
                _buildHeader(context, ref, ratesAsync.isLoading),
                const SizedBox(height: 20),

                // Total Balance Card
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

                // Recent Transactions Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Transactions',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        ref.read(activeTabProvider.notifier).set(2);
                      },
                      child: Text(
                        'View All',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1968C3), // Primary color
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Today's summary & list of transactions
                transactionsAsync.when(
                  data: (txs) => _buildRecentTransactionsList(context, txs, categories, ratesState),
                  loading: () => const Center(child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(),
                  )),
                  error: (err, _) => Center(child: Text('Error: $err')),
                ),
                const SizedBox(height: 80), // Extra spacing for floating bottom bar
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _greetingForTime(DateTime now) {
    final hour = now.hour;
    if (hour >= 5 && hour < 12) return 'Good Morning 👋';
    if (hour >= 12 && hour < 18) return 'Good Afternoon 👋';
    return 'Good Evening 👋';
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref, bool isRefreshingRates) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _greetingForTime(DateTime.now()),
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: const Color(0xFF6B7280),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ref.watch(usernameProvider),
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF111827),
              ),
            ),
          ],
        ),
        // Refresh Rates + Settings Buttons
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
                height: 48,
                width: 48,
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
                    builder: (context) => const SettingsScreen(),
                  ),
                );
              },
              child: Container(
                height: 48,
                width: 48,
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
                  Icons.settings,
                  color: Color(0xFF374151),
                  size: 24,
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
                        color: Color(0xFF132D24), // Very dark green background
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_downward,
                        color: Color(0xFF10B981), // Emerald green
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

  Widget _buildRecentTransactionsList(
    BuildContext context,
    List<Transaction> txs,
    List<CategoryItem> categories,
    ExchangeRatesState ratesState,
  ) {
    if (txs.isEmpty) {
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
              'No transactions logged yet',
              style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 14),
            ),
          ],
        ),
      );
    }

    // Sort transactions by date descending
    final sortedTxs = List<Transaction>.from(txs)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // Group transactions by calendar day and keep all entries from the latest 3 active days
    final Map<DateTime, List<Transaction>> groupedTxs = {};
    final Map<DateTime, Decimal> groupExpenses = {};

    for (var tx in sortedTxs) {
      final dayKey = DateTime(tx.createdAt.year, tx.createdAt.month, tx.createdAt.day);
      if (!groupedTxs.containsKey(dayKey)) {
        if (groupedTxs.length == 3) {
          break;
        }
        groupedTxs[dayKey] = [];
      }
      groupedTxs[dayKey]!.add(tx);
      if (tx.type == TransactionType.expense) {
        groupExpenses[dayKey] =
            (groupExpenses[dayKey] ?? Decimal.zero) + ratesState.toMYR(tx.amount, tx.currency);
      }
    }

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: groupedTxs.entries.map((entry) {
        final dateKey = formatGroupDate(entry.key);
        final groupList = entry.value;
        final totalExpense = groupExpenses[entry.key] ?? Decimal.zero;

        return Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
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
                      '-RM ${CurrencyConverter.format(totalExpense)}',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFD97706), // Yellow/Amber color for expense
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // White card list container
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
                  itemCount: groupList.length,
                  separatorBuilder: (context, index) => Divider(
                    color: Colors.grey.shade100,
                    height: 1,
                    indent: 72,
                  ),
                  itemBuilder: (context, index) {
                    final tx = groupList[index];
                    final categoryColor = _getCategoryColor(tx.category, categories);
                    final categoryIcon = _getCategoryIcon(tx.category, categories);
                    
                    // Format time to HH:mm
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
                            // Icon inside rounded container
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

                            // Transaction Category & Optional Note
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
                                  '${tx.type == TransactionType.income ? '+' : '-'}${CurrencyConverter.formatWithSymbol(tx.amount, tx.currency)}',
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

  // Categories Color helpers
  Color _getCategoryColor(String category, List<CategoryItem> categories) {
    try {
      return categories.firstWhere(
        (c) => c.name.toLowerCase() == category.toLowerCase()
      ).foregroundColor;
    } catch (e) {
      return const Color(0xFF6B7280); // Cool grey fallback
    }
  }

  IconData _getCategoryIcon(String category, List<CategoryItem> categories) {
    try {
      return categories.firstWhere(
        (c) => c.name.toLowerCase() == category.toLowerCase()
      ).icon;
    } catch (e) {
      return Icons.payment_rounded; // Fallback icon
    }
  }
}
