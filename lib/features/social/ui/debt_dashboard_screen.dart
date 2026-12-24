import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:decimal/decimal.dart';

import '../../../core/utils/currency_converter.dart';
import '../../../core/models/social_debt.dart';
import '../providers/debt_provider.dart';
import '../services/reminder_service.dart';
import 'create_split_bill_screen.dart';
import 'split_bill_details_screen.dart';
import '../../shared/ui/bounce_button.dart';

// Notifier to manage toggle state (true = Debtors, false = Splits/History)
class SocialTabNotifier extends Notifier<bool> {
  @override
  bool build() => true;
  void set(bool val) => state = val;
}

final socialTabProvider = NotifierProvider<SocialTabNotifier, bool>(SocialTabNotifier.new);

class DebtDashboardScreen extends ConsumerStatefulWidget {
  const DebtDashboardScreen({super.key});

  @override
  ConsumerState<DebtDashboardScreen> createState() => _DebtDashboardScreenState();
}

class _DebtDashboardScreenState extends ConsumerState<DebtDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDebtorsTab = ref.watch(socialTabProvider);
    final debtorsAsync = ref.watch(allDebtorsProvider);
    final splitsAsync = ref.watch(billSplitsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Selector Tab Toggle (Debtors / Splits) at the top center
              Center(
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () => ref.read(socialTabProvider.notifier).set(true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDebtorsTab ? const Color(0xFF1968C3) : Colors.transparent, // Primary blue color
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Debtors',
                            style: GoogleFonts.outfit(
                              color: isDebtorsTab ? Colors.white : const Color(0xFF6B7280),
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => ref.read(socialTabProvider.notifier).set(false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                          decoration: BoxDecoration(
                            color: !isDebtorsTab ? const Color(0xFF1968C3) : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Events',
                            style: GoogleFonts.outfit(
                              color: !isDebtorsTab ? Colors.white : const Color(0xFF6B7280),
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 2. Title Header & Plus Button Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isDebtorsTab ? 'Social Debt' : 'Split Bill Events',
                          style: GoogleFonts.outfit(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isDebtorsTab 
                              ? 'Track who owes you money for splits'
                              : 'History of all split bill group transactions',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            color: const Color(0xFF6B7280),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Add Split Button
                  BounceButton(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CreateSplitBillScreen()),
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
                        Icons.person_add_alt_1_rounded,
                        color: Color(0xFF374151),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 3. Dynamic Summary Card (Total Owed / Total Split)
              isDebtorsTab
                  ? debtorsAsync.when(
                      data: (debtors) {
                        final pendingDebtors = debtors.where((d) => !d.isPaid).toList();
                        final totalOwed = pendingDebtors.fold(
                          Decimal.zero,
                          (sum, d) => sum + d.amount,
                        );

                        return _buildSummaryCard(totalOwed, pendingDebtors.length, isDebtorsTab);
                      },
                      loading: () => _buildSummaryCard(Decimal.zero, 0, isDebtorsTab, isLoading: true),
                      error: (_, _) => _buildSummaryCard(Decimal.zero, 0, isDebtorsTab),
                    )
                  : splitsAsync.when(
                      data: (splits) {
                        final totalSplits = splits.fold(
                          Decimal.zero,
                          (sum, s) => sum + s.totalAmount,
                        );

                        return _buildSummaryCard(totalSplits, splits.length, isDebtorsTab);
                      },
                      loading: () => _buildSummaryCard(Decimal.zero, 0, isDebtorsTab, isLoading: true),
                      error: (_, _) => _buildSummaryCard(Decimal.zero, 0, isDebtorsTab),
                    ),
              const SizedBox(height: 24),

              // 4. Capsule Search Bar
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  key: const Key('social_debt_search_field'),
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: isDebtorsTab ? 'Search debtors...' : 'Search split descriptions...',
                    hintStyle: GoogleFonts.outfit(
                      color: const Color(0xFF9CA3AF),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF9CA3AF),
                      size: 20,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, color: Color(0xFF9CA3AF), size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 5. Main Content lists
              isDebtorsTab 
                  ? debtorsAsync.when(
                      data: (debtors) => _buildDebtorsList(context, ref, debtors),
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Center(child: Text('Error: $err')),
                    )
                  : splitsAsync.when(
                      data: (splits) => _buildSplitsList(context, splits),
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Center(child: Text('Error: $err')),
                    ),
              const SizedBox(height: 80), // Space for floating bottom bar
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(Decimal total, int count, bool isDebtorsTab, {bool isLoading = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1F1F23),
            Color(0xFF0F0F11),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isDebtorsTab ? 'Total Friends Debt Owed to You' : 'Total Group Money Split',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 13,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 10),
          isLoading
              ? const SizedBox(
                  height: 38,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Text(
                  'RM ${CurrencyConverter.format(total)}',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
          const SizedBox(height: 14),
          // Active Debtors Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isDebtorsTab ? '$count Friends Pending' : '$count Events Created',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDebtorsList(BuildContext context, WidgetRef ref, List<Debtor> debtors) {
    final pending = debtors.where((d) => !d.isPaid).toList();
    if (pending.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40.0),
          child: Text(
            'No pending debts! Everyone is settled.',
            style: GoogleFonts.outfit(
              color: const Color(0xFF9CA3AF),
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    // Build a map of splitId -> description for quick lookup
    final splitsAsync = ref.watch(billSplitsProvider);
    final splitsMap = <String, String>{};
    splitsAsync.whenData((splits) {
      for (final s in splits) {
        splitsMap[s.id] = s.description;
      }
    });

    // Apply search filter
    final query = _searchQuery.toLowerCase().trim();
    final filteredPending = query.isEmpty
        ? pending
        : pending.where((d) {
            final nameMatch = d.name.toLowerCase().contains(query);
            final splitDescription = (splitsMap[d.billSplitId] ?? '').toLowerCase();
            final descMatch = splitDescription.contains(query);
            final amountMatch = CurrencyConverter.format(d.amount).contains(query);
            return nameMatch || descMatch || amountMatch;
          }).toList();

    if (filteredPending.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40.0),
          child: Text(
            'No matching debtors found.',
            style: GoogleFonts.outfit(
              color: const Color(0xFF9CA3AF),
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    return Container(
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
        itemCount: filteredPending.length,
        separatorBuilder: (context, index) => Divider(
          color: Colors.grey.shade100,
          height: 1,
          indent: 72,
        ),
        itemBuilder: (context, index) {
          final debtor = filteredPending[index];
          final trimmedName = debtor.name.trim();
          final initial = trimmedName.isEmpty ? '?' : trimmedName[0].toUpperCase();
          final splitDescription = splitsMap[debtor.billSplitId] ?? 'Split Bill';

          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
            leading: Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF1968C3).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: GoogleFonts.outfit(
                  color: const Color(0xFF1968C3),
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            title: Text(
              debtor.name,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: const Color(0xFF1F2937),
              ),
            ),
            subtitle: Text(
              splitDescription,
              style: GoogleFonts.outfit(
                fontSize: 12,
                color: const Color(0xFF9CA3AF),
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'RM ${CurrencyConverter.format(debtor.amount)}',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: const Color(0xFFEF4444), // Red for debt outstanding
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF9CA3AF)),
              ],
            ),
            onTap: () => _showSettlementDialog(context, ref, debtor, splitDescription),
          );
        },
      ),
    );
  }

  Widget _buildSplitsList(BuildContext context, List<BillSplit> splits) {
    if (splits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40.0),
          child: Text(
            'No split events recorded yet.',
            style: GoogleFonts.outfit(
              color: const Color(0xFF9CA3AF),
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    // Apply search filter
    final query = _searchQuery.toLowerCase().trim();
    final filteredSplits = query.isEmpty
        ? splits
        : splits.where((s) {
            final descMatch = s.description.toLowerCase().contains(query);
            final amountMatch = CurrencyConverter.format(s.totalAmount).contains(query);
            return descMatch || amountMatch;
          }).toList();

    if (filteredSplits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40.0),
          child: Text(
            'No matching events found.',
            style: GoogleFonts.outfit(
              color: const Color(0xFF9CA3AF),
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    return Container(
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
        itemCount: filteredSplits.length,
        separatorBuilder: (context, index) => Divider(
          color: Colors.grey.shade100,
          height: 1,
          indent: 72,
        ),
        itemBuilder: (context, index) {
          final split = filteredSplits[index];
          
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            leading: Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.restaurant_menu_rounded,
                color: Color(0xFF10B981),
                size: 20,
              ),
            ),
            title: Text(
              split.description,
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: const Color(0xFF1F2937),
              ),
            ),
            subtitle: Text(
              split.createdAt.toString().split(' ')[0],
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: const Color(0xFF9CA3AF),
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'RM ${CurrencyConverter.format(split.totalAmount)}',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF9CA3AF)),
              ],
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SplitBillDetailsScreen(split: split),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showSettlementDialog(BuildContext context, WidgetRef ref, Debtor debtor, String splitDescription) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SafeArea(
            top: false,
            bottom: false,
            child: Container(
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
              padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top drag handle indicator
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
                  const SizedBox(height: 20),

                  // Title & Amount
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Settle Debt: ${debtor.name}',
                          style: GoogleFonts.outfit(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'RM ${CurrencyConverter.format(debtor.amount)}',
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Reminder Header
                  Text(
                    'SEND PAYMENT REMINDER',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF9CA3AF),
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // WhatsApp & Telegram row
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => ReminderService.sendWhatsAppReminder(debtor, splitDescription),
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.message, color: Color(0xFF15803D), size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  'WhatsApp',
                                  style: GoogleFonts.outfit(
                                    color: const Color(0xFF15803D),
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => ReminderService.sendTelegramReminder(debtor, splitDescription),
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.send, color: Color(0xFF1D4ED8), size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  'Telegram',
                                  style: GoogleFonts.outfit(
                                    color: const Color(0xFF1D4ED8),
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Action Buttons Row (Cancel / Mark as Paid)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Cancel Button
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ),
                      // Mark as Paid Button
                      ElevatedButton(
                        onPressed: () {
                          ref.read(allDebtorsProvider.notifier).markAsPaid(debtor.id, true);
                          ref.invalidate(billSplitsProvider);
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1968C3), // Primary blue
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          'Mark as Paid',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
