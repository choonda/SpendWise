import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:decimal/decimal.dart';

import '../../../core/models/transaction.dart';
import '../../../core/providers/exchange_rates_provider.dart';
import '../../../core/utils/currency_converter.dart';
import '../../ledger/providers/calendar_provider.dart';
import '../../ledger/providers/transactions_provider.dart';
import '../../ledger/providers/categories_provider.dart';
import '../../shared/ui/home_screen.dart';
import '../providers/spending_provider.dart';
import 'category_transactions_sheet.dart';
import 'weekly_spending_screen.dart';
import '../../ledger/ui/calendar_view_screen.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spendingAsync = ref.watch(spendingByCategoryProvider);
    final transactionsAsync = ref.watch(transactionsProvider);
    final calendar = ref.watch(calendarProvider);
    final selectedMonth = ref.watch(selectedMonthProvider);
    final focusedDay = ref.watch(calendarFocusedDayProvider);
    final categories = ref.watch(categoriesProvider);
    final breakdownType = ref.watch(breakdownTypeProvider);
    final ratesState = ref.watch(exchangeRatesProvider).value ?? ExchangeRatesState.fallback;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6), // Matches light grey background in screenshots
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Section
                    _buildHeader(context),
                    const SizedBox(height: 20),

                    // Calendar Widget Card
                    _buildCalendarCard(context, ref, calendar, focusedDay, ratesState),
                    const SizedBox(height: 28),

                    // Expense Breakdown Section Header
                    _buildBreakdownHeader(context, ref),
                    const SizedBox(height: 14),

                    // Month pills row
                    _MonthPillsBar(selectedMonth: selectedMonth),
                    const SizedBox(height: 24),

                    // Pie Chart & Category Progress Bars
                    spendingAsync.when(
                      data: (spending) => _buildBreakdownDetails(
                        context,
                        ref,
                        spending,
                        transactionsAsync,
                        categories,
                        breakdownType,
                        selectedMonth,
                        focusedDay,
                      ),
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.0),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (err, _) => Center(child: Text('Error loading spending: $err')),
                    ),
                    const SizedBox(height: 80), // Padding for floating bottom bar
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Analytics',
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Spending Trend',
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: const Color(0xFF6B7280),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        // Action Icons
        Row(
          children: [
            Container(
              height: 40,
              width: 40,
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
              child: IconButton(
                icon: const Icon(Icons.calendar_today_outlined, size: 18, color: Color(0xFF4B5563)),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const WeeklySpendingScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCalendarCard(
    BuildContext context,
    WidgetRef ref,
    Map<DateTime, List<Transaction>> calendar,
    DateTime focusedDay,
    ExchangeRatesState ratesState,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6), // Light grey background behind cells matching the screenshot
        border: Border.all(color: Colors.white, width: 1.0), // Premium white border
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: TableCalendar(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: focusedDay,
        selectedDayPredicate: (day) => isSameDay(focusedDay, day),
        onHeaderTapped: (date) {
          _showMonthYearPicker(context, ref, date);
        },
        onPageChanged: (newFocusedDay) {
          final currentFocused = ref.read(calendarFocusedDayProvider);
          if (newFocusedDay.month != currentFocused.month ||
              newFocusedDay.year != currentFocused.year) {
            ref.read(calendarFocusedDayProvider.notifier).set(newFocusedDay);
            ref.read(selectedMonthProvider.notifier).set(newFocusedDay.month);
          }
        },
        onDaySelected: (selectedDay, focused) {
          ref.read(calendarFocusedDayProvider.notifier).set(selectedDay);
          ref.read(selectedMonthProvider.notifier).set(selectedDay.month);
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (BuildContext context) {
              return ActivityDetailsSheet(date: selectedDay);
            },
          );
        },
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: const Color(0xFF1F2937),
          ),
          leftChevronIcon: const Icon(Icons.chevron_left_rounded, color: Color(0xFF374151)),
          rightChevronIcon: const Icon(Icons.chevron_right_rounded, color: Color(0xFF374151)),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: GoogleFonts.outfit(color: const Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500),
          weekendStyle: GoogleFonts.outfit(color: const Color(0xFF9CA3AF), fontSize: 11, fontWeight: FontWeight.w500),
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
            ratesState: ratesState,
          ),
          todayBuilder: (context, date, _) => _buildCalendarDay(
            context: context,
            date: date,
            isToday: true,
            calendar: calendar,
            ratesState: ratesState,
          ),
          defaultBuilder: (context, date, _) => _buildCalendarDay(
            context: context,
            date: date,
            isToday: isSameDay(date, DateTime.now()),
            calendar: calendar,
            ratesState: ratesState,
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarDay({
    required BuildContext context,
    required DateTime date,
    required bool isToday,
    required Map<DateTime, List<Transaction>> calendar,
    required ExchangeRatesState ratesState,
  }) {
    final dateKey = DateTime(date.year, date.month, date.day);
    final dayTxs = calendar[dateKey] ?? [];

    Decimal expenseSum = Decimal.zero;
    Decimal incomeSum = Decimal.zero;
    for (var tx in dayTxs) {
      final amountInMYR = ratesState.toMYR(tx.amount, tx.currency);
      if (tx.type == TransactionType.expense) {
        expenseSum += amountInMYR;
      } else if (tx.type == TransactionType.income) {
        incomeSum += amountInMYR;
      }
    }
    final net = incomeSum - expenseSum;
    final hasTransactions = dayTxs.isNotEmpty;

    // Normal day: White cell, dark grey text
    Color cellBgColor = Colors.white;
    Color dayTextColor = const Color(0xFF1F2937);
    Color? amountColor;

    if (hasTransactions) {
      cellBgColor = const Color(0xFF1968C3); // App primary blue color for transaction days
      dayTextColor = Colors.white;
      amountColor = Colors.white.withValues(alpha: 0.9);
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

  void _showMonthYearPicker(BuildContext context, WidgetRef ref, DateTime initialDate) {
    final List<String> months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final List<int> years = List.generate(11, (index) => 2020 + index); // 2020 to 2030

    int selectedMonthIndex = initialDate.month - 1;
    int selectedYearIndex = years.indexOf(initialDate.year);
    if (selectedYearIndex == -1) {
      selectedYearIndex = years.indexOf(DateTime.now().year);
      if (selectedYearIndex == -1) selectedYearIndex = 6; // fallback
    }

    final monthController = FixedExtentScrollController(initialItem: selectedMonthIndex);
    final yearController = FixedExtentScrollController(initialItem: selectedYearIndex);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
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
                    borderRadius: BorderRadius.circular(36), // Rounded card corners matching activity details card
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 24,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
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
                      
                      // Title
                      Text(
                        'Select Month and Year',
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Cupertino Pickers side-by-side with a highlight overlay
                      SizedBox(
                        height: 180,
                        child: Stack(
                          children: [
                            // Custom center selection highlight overlay (matches screenshot)
                            Center(
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1968C3).withValues(alpha: 0.08), // Light primary color tint
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFF1968C3).withValues(alpha: 0.15),
                                    width: 1,
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                // Months Scroll Picker
                                Expanded(
                                  child: CupertinoPicker(
                                    scrollController: monthController,
                                    itemExtent: 44,
                                    onSelectedItemChanged: (int index) {
                                      selectedMonthIndex = index;
                                    },
                                    selectionOverlay: const SizedBox.shrink(), // Hides default overlay so ours is visible
                                    children: months.map((month) {
                                      return Center(
                                        child: Text(
                                          month,
                                          style: GoogleFonts.outfit(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF1F2937),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                                // Years Scroll Picker
                                Expanded(
                                  child: CupertinoPicker(
                                    scrollController: yearController,
                                    itemExtent: 44,
                                    onSelectedItemChanged: (int index) {
                                      selectedYearIndex = index;
                                    },
                                    selectionOverlay: const SizedBox.shrink(), // Hides default overlay so ours is visible
                                    children: years.map((year) {
                                      return Center(
                                        child: Text(
                                          '$year',
                                          style: GoogleFonts.outfit(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF1F2937),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Action Buttons Row (Cancel / Confirm)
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
                          // Confirm Button
                          ElevatedButton(
                            onPressed: () {
                              final selectedMonth = selectedMonthIndex + 1;
                              final selectedYear = years[selectedYearIndex];
                              
                              // Update focused day and month providers
                              ref.read(calendarFocusedDayProvider.notifier).set(
                                DateTime(selectedYear, selectedMonth, 1),
                              );
                              ref.read(selectedMonthProvider.notifier).set(selectedMonth);
                              
                              Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1968C3), // Primary blue
                              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              'Confirm',
                              style: GoogleFonts.outfit(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBreakdownHeader(BuildContext context, WidgetRef ref) {
    final breakdownType = ref.watch(breakdownTypeProvider);
    final isExpense = breakdownType == TransactionType.expense;
    final focusedDay = ref.watch(calendarFocusedDayProvider);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  isExpense ? 'Expense Breakdown' : 'Income Breakdown',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1F2937),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.sync_rounded, size: 20, color: Color(0xFF1968C3)),
                onPressed: () {
                  final current = ref.read(breakdownTypeProvider);
                  ref.read(breakdownTypeProvider.notifier).set(
                      current == TransactionType.expense
                          ? TransactionType.income
                          : TransactionType.expense);
                },
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Year Dropdown
        PopupMenuButton<int>(
          initialValue: focusedDay.year,
          position: PopupMenuPosition.under,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          onSelected: (int year) {
            final currentFocused = ref.read(calendarFocusedDayProvider);
            ref.read(calendarFocusedDayProvider.notifier).set(
              DateTime(year, currentFocused.month, currentFocused.day),
            );
          },
          itemBuilder: (BuildContext context) {
            final currentYear = DateTime.now().year;
            final years = [currentYear - 2, currentYear - 1, currentYear, currentYear + 1, currentYear + 2];
            return [
              for (final y in years)
                PopupMenuItem<int>(
                  value: y,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$y',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: y == focusedDay.year
                              ? const Color(0xFF1968C3)
                              : const Color(0xFF1F2937),
                        ),
                      ),
                      if (y == focusedDay.year)
                        const Icon(
                          Icons.check_rounded,
                          color: Color(0xFF1968C3),
                          size: 16,
                        ),
                    ],
                  ),
                ),
              ),
            ];
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Text(
                  '${focusedDay.year}',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF374151),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF374151)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBreakdownDetails(
    BuildContext context,
    WidgetRef ref,
    Map<String, Decimal> spending,
    AsyncValue<List<Transaction>> transactionsAsync,
    List<CategoryItem> categories,
    TransactionType breakdownType,
    int selectedMonth,
    DateTime focusedDay,
  ) {
    final isExpense = breakdownType == TransactionType.expense;

    if (spending.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Icon(Icons.pie_chart_outline_rounded, color: Colors.grey.shade300, size: 48),
            const SizedBox(height: 12),
            Text(
              isExpense ? 'No expense data for this month' : 'No income data for this month',
              style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 14),
            ),
          ],
        ),
      );
    }

    // Sum total amount
    Decimal totalAmount = Decimal.zero;
    for (var val in spending.values) {
      totalAmount += val;
    }

    // Build sections for the pie chart
    final List<PieChartSectionData> chartSections = spending.entries.map((entry) {
      final category = entry.key;
      final val = entry.value;
      final percent = totalAmount > Decimal.zero ? (val.toDouble() / totalAmount.toDouble()) * 100 : 0.0;
      
      final color = _getCategoryColor(category, categories);

      return PieChartSectionData(
        color: color,
        value: val.toDouble(),
        title: '${percent.toStringAsFixed(0)}%',
        radius: 36,
        showTitle: true,
        titleStyle: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    void showCategorySheet(String categoryName) {
      HapticFeedback.selectionClick();
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => CategoryTransactionsSheet(
          category: categoryName,
          breakdownType: breakdownType,
          month: selectedMonth,
          year: focusedDay.year,
        ),
      );
    }

    return Column(
      children: [
        // Pie Chart Card
        Container(
          height: 200,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
              ),
            ],
          ),
          padding: const EdgeInsets.all(32),
          child: Row(
            children: [
              // Chart
              Expanded(
                flex: 5,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 3,
                    centerSpaceRadius: 44,
                    sections: chartSections,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              // Simple side legend
              Expanded(
                flex: 5,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: spending.entries.map((e) {
                    final percent = totalAmount > Decimal.zero ? (e.value.toDouble() / totalAmount.toDouble()) * 100 : 0.0;
                    final color = _getCategoryColor(e.key, categories);
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => showCategorySheet(e.key),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                e.key,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF374151),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${percent.toStringAsFixed(0)}%',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // Categories Breakdown header row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isExpense ? 'Categories Expenses' : 'Categories Income',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1F2937),
              ),
            ),
            Text(
              '${isExpense ? '-' : '+'}RM ${CurrencyConverter.format(totalAmount)}',
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isExpense ? const Color(0xFF1F2937) : const Color(0xFF10B981), // Emerald/Green for Income total
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // List of categories with progress bars (interactive and clickable)
        ...spending.entries.map((entry) {
          final category = entry.key;
          final val = entry.value;
          final percent = totalAmount > Decimal.zero ? (val.toDouble() / totalAmount.toDouble()) * 100 : 0.0;
          final categoryColor = _getCategoryColor(category, categories);
          final categoryIcon = _getCategoryIcon(category, categories);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => showCategorySheet(category),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: categoryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          categoryIcon,
                          color: categoryColor,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category,
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${percent.toStringAsFixed(1)}% of total ${isExpense ? 'expenses' : 'income'}',
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: const Color(0xFF9CA3AF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${isExpense ? '-' : '+'}RM ${CurrencyConverter.format(val)}',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isExpense ? const Color(0xFFD97706) : const Color(0xFF10B981), // Amber for expense, Emerald/Green for income
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: Colors.grey.shade400,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Progress Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: totalAmount > Decimal.zero ? val.toDouble() / totalAmount.toDouble() : 0.0,
                      backgroundColor: const Color(0xFFF3F4F6),
                      valueColor: AlwaysStoppedAnimation<Color>(categoryColor),
                      minHeight: 5,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Color _getCategoryColor(String category, List<CategoryItem> categories) {
    try {
      return categories.firstWhere(
        (c) => c.name.toLowerCase() == category.toLowerCase()
      ).foregroundColor;
    } catch (e) {
      return const Color(0xFF6B7280);
    }
  }

  IconData _getCategoryIcon(String category, List<CategoryItem> categories) {
    try {
      return categories.firstWhere(
        (c) => c.name.toLowerCase() == category.toLowerCase()
      ).icon;
    } catch (e) {
      return Icons.payment_rounded;
    }
  }
}

class _MonthPillsBar extends ConsumerStatefulWidget {
  final int selectedMonth;

  const _MonthPillsBar({required this.selectedMonth});

  @override
  ConsumerState<_MonthPillsBar> createState() => _MonthPillsBarState();
}

class _MonthPillsBarState extends ConsumerState<_MonthPillsBar> {
  static const List<Map<String, Object>> _months = [
    {'label': 'Jan', 'val': 1},
    {'label': 'Feb', 'val': 2},
    {'label': 'Mar', 'val': 3},
    {'label': 'Apr', 'val': 4},
    {'label': 'May', 'val': 5},
    {'label': 'Jun', 'val': 6},
    {'label': 'Jul', 'val': 7},
    {'label': 'Aug', 'val': 8},
    {'label': 'Sep', 'val': 9},
    {'label': 'Oct', 'val': 10},
    {'label': 'Nov', 'val': 11},
    {'label': 'Dec', 'val': 12},
  ];

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _listKey = GlobalKey();
  final List<GlobalKey> _pillKeys = List.generate(12, (_) => GlobalKey());

  @override
  void initState() {
    super.initState();
    _scrollToSelectedMonth(widget.selectedMonth, animate: false);
  }

  @override
  void didUpdateWidget(covariant _MonthPillsBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedMonth != widget.selectedMonth) {
      _scrollToSelectedMonth(widget.selectedMonth, animate: true);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Scrolls ONLY this horizontal month pills bar without affecting outer PageView/Scrollables.
  void _scrollToSelectedMonth(int month, {required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final index = month - 1;
      if (index < 0 || index >= _pillKeys.length) return;
      final pillBox = _pillKeys[index].currentContext?.findRenderObject() as RenderBox?;
      final listBox = _listKey.currentContext?.findRenderObject() as RenderBox?;
      if (pillBox == null || listBox == null) return;

      final pillLeftInViewport = pillBox.localToGlobal(Offset.zero, ancestor: listBox).dx;
      final currentOffset = _scrollController.offset;
      final viewportWidth = _scrollController.position.viewportDimension;
      final pillCenterInContent = currentOffset + pillLeftInViewport + (pillBox.size.width / 2);
      final targetOffset = (pillCenterInContent - viewportWidth / 2)
          .clamp(0.0, _scrollController.position.maxScrollExtent);

      if ((targetOffset - currentOffset).abs() < 1.0) return;
      if (animate) {
        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      } else {
        _scrollController.jumpTo(targetOffset);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(activeTabProvider, (previous, next) {
      if (next == 2 && previous != 2) {
        _scrollToSelectedMonth(DateTime.now().month, animate: false);
      }
    });

    return SingleChildScrollView(
      key: _listKey,
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _months.map((m) {
          final monthVal = m['val'] as int;
          final isSelected = monthVal == widget.selectedMonth;
          return Padding(
            key: _pillKeys[monthVal - 1],
            padding: const EdgeInsets.only(right: 8.0),
            child: GestureDetector(
              onTap: () {
                ref.read(selectedMonthProvider.notifier).set(monthVal);
                final currentFocused = ref.read(calendarFocusedDayProvider);
                ref
                    .read(calendarFocusedDayProvider.notifier)
                    .set(DateTime(currentFocused.year, monthVal, 1));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF1968C3) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    if (!isSelected)
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 4,
                      ),
                  ],
                ),
                child: Text(
                  m['label'] as String,
                  style: GoogleFonts.outfit(
                    color: isSelected ? Colors.white : const Color(0xFF6B7280),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
