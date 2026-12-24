import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/transaction.dart';
import '../../../core/models/account.dart';
import '../../../core/utils/currency_converter.dart';
import '../../accounts/providers/accounts_provider.dart';
import '../providers/calendar_provider.dart';
import '../providers/categories_provider.dart';
import 'quick_log_screen.dart';
import 'transaction_details_screen.dart';

class CalendarViewScreen extends ConsumerStatefulWidget {
  const CalendarViewScreen({super.key});

  @override
  ConsumerState<CalendarViewScreen> createState() => _CalendarViewScreenState();
}

class _CalendarViewScreenState extends ConsumerState<CalendarViewScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  void _showActivityDetailsSheet(BuildContext context, DateTime date) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return ActivityDetailsSheet(date: date);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final calendar = ref.watch(calendarProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F4F6),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1F2937), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Ledger Calendar',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: const Color(0xFF1F2937),
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6), // Light grey background behind cells matching the screenshot
                border: Border.all(color: Colors.white, width: 1.0), // Premium white border
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: TableCalendar(
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2030, 12, 31),
                focusedDay: _focusedDay,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });
                  _showActivityDetailsSheet(context, selectedDay);
                },
                eventLoader: (day) {
                  final date = DateTime(day.year, day.month, day.day);
                  return calendar[date] ?? [];
                },
                headerStyle: HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: const Color(0xFF1F2937),
                  ),
                  leftChevronIcon: const Icon(Icons.chevron_left_rounded, color: Color(0xFF4B5563)),
                  rightChevronIcon: const Icon(Icons.chevron_right_rounded, color: Color(0xFF4B5563)),
                ),
                daysOfWeekStyle: DaysOfWeekStyle(
                  weekdayStyle: GoogleFonts.outfit(color: const Color(0xFF6B7280), fontSize: 12, fontWeight: FontWeight.w500),
                  weekendStyle: GoogleFonts.outfit(color: const Color(0xFFEF4444), fontSize: 12, fontWeight: FontWeight.w500),
                ),
                calendarStyle: const CalendarStyle(
                  outsideDaysVisible: false,
                ),
                calendarBuilders: CalendarBuilders(
                  selectedBuilder: (context, date, _) => _buildCalendarDay(
                    context: context,
                    date: date,
                    isToday: isSameDay(date, DateTime.now()),
                    calendar: calendar,
                  ),
                  todayBuilder: (context, date, _) => _buildCalendarDay(
                    context: context,
                    date: date,
                    isToday: true,
                    calendar: calendar,
                  ),
                  defaultBuilder: (context, date, _) => _buildCalendarDay(
                    context: context,
                    date: date,
                    isToday: isSameDay(date, DateTime.now()),
                    calendar: calendar,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarDay({
    required BuildContext context,
    required DateTime date,
    required bool isToday,
    required Map<DateTime, List<Transaction>> calendar,
  }) {
    final dateKey = DateTime(date.year, date.month, date.day);
    final dayTxs = calendar[dateKey] ?? [];

    Decimal expenseSum = Decimal.zero;
    Decimal incomeSum = Decimal.zero;
    for (var tx in dayTxs) {
      if (tx.type == TransactionType.expense) {
        expenseSum += tx.amount;
      } else if (tx.type == TransactionType.income) {
        incomeSum += tx.amount;
      }
    }
    final net = incomeSum - expenseSum;
    final hasTransactions = dayTxs.isNotEmpty;

    // Normal day: White cell, dark grey text
    Color cellBgColor = Colors.white;
    Color dayTextColor;
    Color? amountColor;

    final isWeekend = date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

    if (hasTransactions) {
      cellBgColor = const Color(0xFF1968C3); // App primary blue color for transaction days
      dayTextColor = Colors.white;
      amountColor = Colors.white.withValues(alpha: 0.9);
    } else {
      dayTextColor = isWeekend ? const Color(0xFFEF4444) : const Color(0xFF1F2937);
    }

    Border? border;
    if (isToday) {
      // Thin dark border for today
      border = Border.all(
        color: hasTransactions ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF4B5563),
        width: 1.2,
      );
    }

    String amountText = '';
    if (hasTransactions) {
      final formatted = CurrencyConverter.format(net.abs());
      final sign = net > Decimal.zero ? '+' : (net < Decimal.zero ? '-' : '');
      amountText = '$sign$formatted';
    }

    return Container(
      margin: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: cellBgColor,
        borderRadius: BorderRadius.circular(12),
        border: border,
        boxShadow: [
          if (!hasTransactions)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
        ],
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${date.day}',
            style: GoogleFonts.outfit(
              color: dayTextColor,
              fontWeight: isToday || hasTransactions ? FontWeight.bold : FontWeight.w500,
              fontSize: 14,
            ),
          ),
          if (hasTransactions) ...[
            const SizedBox(height: 1),
            Text(
              amountText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: amountColor,
                fontSize: 8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ActivityDetailsSheet extends ConsumerWidget {
  final DateTime date;

  const ActivityDetailsSheet({super.key, required this.date});

  String _formatLongDate(DateTime d) {
    final List<String> monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${monthNames[d.month - 1]} ${d.day}, ${d.year}';
  }

  String _formatWeekdayDate(DateTime d) {
    final List<String> weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    final List<String> fullMonthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${weekdays[d.weekday - 1]}, ${fullMonthNames[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calendar = ref.watch(calendarProvider);
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final transactions = calendar[normalizedDate] ?? [];
    final categories = ref.watch(categoriesProvider);

    // Compute total expense for this day
    Decimal totalExpense = Decimal.zero;
    for (var tx in transactions) {
      if (tx.type == TransactionType.expense) {
        totalExpense += tx.amount;
      }
    }

    const terracottaOrange = Color(0xFFD86A3E); // Terracotta orange from screenshot
    const primaryBlue = Color(0xFF1968C3);      // App's primary blue color

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Container(
          height: MediaQuery.of(context).size.height * 0.55,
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
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Activity Details',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                  Text(
                    _formatLongDate(date),
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: const Color(0xFF6B7280),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatWeekdayDate(date),
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: const Color(0xFF6B7280),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (totalExpense > Decimal.zero)
                    Text(
                      '-RM ${CurrencyConverter.format(totalExpense)}',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: terracottaOrange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (transactions.isNotEmpty)
                Flexible(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                      final tx = transactions[index];
                      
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
                      final accounts = ref.watch(accountsProvider).value ?? [];
                      final accountName = accounts.firstWhere(
                        (a) => a.id == tx.accountId, 
                        orElse: () => Account(id: '', name: 'Cash', type: AccountType.cash, balance: Decimal.zero)
                      ).name;

                      // Display note + account name if note exists, otherwise just account name (matching screenshot)
                      final subtitleText = (tx.note != null && tx.note!.isNotEmpty)
                          ? '${tx.note} • $accountName'
                          : accountName;

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                        leading: Container(
                          height: 48,
                          width: 48,
                          decoration: BoxDecoration(
                            color: categoryColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            categoryIcon,
                            color: categoryColor,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          tx.category,
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                        subtitle: Text(
                          subtitleText,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: const Color(0xFF9CA3AF),
                            fontWeight: FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${tx.type == TransactionType.income ? '+' : '-'}RM ${CurrencyConverter.format(tx.amount)}',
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
                        onTap: () {
                          Navigator.pop(context); // Close bottom sheet
                          Navigator.push(
                            context,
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
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long, color: Colors.grey.shade300, size: 44),
                      const SizedBox(height: 8),
                      Text(
                        'No transactions for this day',
                        style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => QuickLogScreen(initialDate: date),
                    ),
                  );
                },
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    color: primaryBlue,
                    borderRadius: BorderRadius.circular(26), // Stadium-like rounding
                    boxShadow: [
                      BoxShadow(
                        color: primaryBlue.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Add Transaction',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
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
