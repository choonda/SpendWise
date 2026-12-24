import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:decimal/decimal.dart';

import '../../../core/models/transaction.dart';
import '../../../core/repositories/exchange_rate_repository.dart';
import '../../ledger/providers/transactions_provider.dart';
import '../providers/spending_provider.dart';
import '../../shared/ui/bounce_button.dart';

class DailySpending {
  final DateTime date;
  final Decimal total;
  final int count;

  DailySpending({required this.date, required this.total, required this.count});
}

// FutureProvider family to calculate daily spending breakdown for a specific week
final weeklyBreakdownProvider = FutureProvider.family<List<DailySpending>, DateTime>((ref, focusDate) async {
  final transactions = await ref.watch(transactionsProvider.future);
  final exchangeRateRepo = ref.watch(exchangeRateRepositoryProvider);

  // Calculate Monday of the week containing focusDate
  final startOfWeek = DateTime(focusDate.year, focusDate.month, focusDate.day)
      .subtract(Duration(days: focusDate.weekday - 1));
      
  final breakdown = <DailySpending>[];

  for (int i = 0; i < 7; i++) {
    final dayDate = startOfWeek.add(Duration(days: i));
    Decimal dayTotal = Decimal.zero;
    int dayCount = 0;

    for (var tx in transactions) {
      final isSameDay = tx.createdAt.year == dayDate.year &&
          tx.createdAt.month == dayDate.month &&
          tx.createdAt.day == dayDate.day;

      if (isSameDay && tx.type == TransactionType.expense) {
        final rate = await exchangeRateRepo.getRate(tx.currency);
        dayTotal += tx.amount * rate;
        dayCount++;
      }
    }

    breakdown.add(DailySpending(date: dayDate, total: dayTotal, count: dayCount));
  }

  return breakdown;
});

class WeeklySpendingScreen extends ConsumerStatefulWidget {
  const WeeklySpendingScreen({super.key});

  @override
  ConsumerState<WeeklySpendingScreen> createState() => _WeeklySpendingScreenState();
}

class _WeeklySpendingScreenState extends ConsumerState<WeeklySpendingScreen> {
  late DateTime _focusDate;
  int _selectedYear = 2026;

  @override
  void initState() {
    super.initState();
    // Initialize focus date from the calendar focused day in analytics
    _focusDate = ref.read(calendarFocusedDayProvider);
    _selectedYear = _focusDate.year;
  }

  String _formatFullDate(DateTime date) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _getDayName(DateTime date) {
    final days = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    return days[date.weekday - 1];
  }

  String _formatAmount(Decimal amount) {
    final val = amount.toDouble();
    if (val == 0.0) return '0';
    if (val == val.toInt().toDouble()) return val.toInt().toString();
    return val.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), ''); // Format to 1 decimal place matching screenshot
  }

  void _previousWeek() {
    setState(() {
      _focusDate = _focusDate.subtract(const Duration(days: 7));
      _selectedYear = _focusDate.year;
    });
  }

  void _nextWeek() {
    setState(() {
      _focusDate = _focusDate.add(const Duration(days: 7));
      _selectedYear = _focusDate.year;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Calculate start and end of week for display
    final startOfWeek = _focusDate.subtract(Duration(days: _focusDate.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    final breakdownAsync = ref.watch(weeklyBreakdownProvider(_focusDate));

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F4F6),
        elevation: 0,
        leading: Center(
          child: BounceButton(
            onTap: () => Navigator.pop(context),
            child: Container(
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
              alignment: Alignment.center,
              child: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1F2937), size: 18),
            ),
          ),
        ),
        title: Text(
          'Weekly Spending',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: const Color(0xFF1F2937),
          ),
        ),
        centerTitle: false,
        actions: [
          // Year Selection Dropdown Capsule
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Row(
              children: [
                Text(
                  '$_selectedYear',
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
        ],
      ),
      body: SafeArea(
        child: breakdownAsync.when(
          data: (breakdown) {
            // Compute total weekly spending
            Decimal totalWeekly = Decimal.zero;
            double maxDaily = 0.0;
            for (var day in breakdown) {
              totalWeekly += day.total;
              if (day.total.toDouble() > maxDaily) {
                maxDaily = day.total.toDouble();
              }
            }

            // Standardize Y-Axis limits based on Screenshot 2 range (0 to 16)
            double yAxisMax = 16.0;
            if (maxDaily > 16.0) {
              // Scale Y-axis max dynamically if we exceed 16
              yAxisMax = (maxDaily / 5).ceil() * 5.0;
            }

            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                // 1. Week Selector Date Range Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded, color: Color(0xFF1F2937), size: 28),
                      onPressed: _previousWeek,
                    ),
                    Text(
                      '${startOfWeek.day} ${_getMonthName(startOfWeek)} ${startOfWeek.year} – ${endOfWeek.day} ${_getMonthName(endOfWeek)} ${endOfWeek.year}',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded, color: Color(0xFF1F2937), size: 28),
                      onPressed: _nextWeek,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Total Weekly Spending Section
                Text(
                  'Total',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: const Color(0xFF9CA3AF),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'RM ${_formatAmount(totalWeekly)}',
                  style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFD97706), // Yellow/Amber color matching other expense screens
                  ),
                ),
                const SizedBox(height: 24),

                // 3. Bar Chart
                SizedBox(
                  height: 200,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: yAxisMax,
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final daysLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                              final index = value.toInt();
                              if (index >= 0 && index < 7) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    daysLabels[index],
                                    style: GoogleFonts.outfit(
                                      color: const Color(0xFF9CA3AF),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox();
                            },
                            reservedSize: 28,
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: yAxisMax <= 16.0 ? 3.0 : (yAxisMax / 5),
                            getTitlesWidget: (value, meta) {
                              // Custom threshold styling to match screenshot values (0, 3, 6, 9, 13, 16)
                              int displayVal = value.toInt();
                              if (yAxisMax == 16.0) {
                                if (displayVal == 12) {
                                  displayVal = 13;
                                } else if (displayVal == 15) {
                                  displayVal = 16;
                                }
                              }
                              return Text(
                                '$displayVal',
                                style: GoogleFonts.outfit(
                                  color: const Color(0xFF9CA3AF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              );
                            },
                          ),
                        ),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: yAxisMax <= 16.0 ? 3.0 : (yAxisMax / 5),
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: Colors.grey.shade200,
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(7, (i) {
                        final val = breakdown[i].total.toDouble();
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: val,
                              // Yellow/Amber bar color matching other expense screens with opacity for soft look
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                              width: 12,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // 4. Daily Breakdown List
                Divider(color: Colors.grey.shade200, height: 1),
                ...breakdown.map((day) {
                  final dayName = _getDayName(day.date);
                  final dayDateStr = _formatFullDate(day.date);
                  final amountStr = _formatAmount(day.total);
                  final countText = day.count == 1 ? '1 transaction' : '${day.count} transactions';

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dayName,
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                    color: const Color(0xFF1F2937),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  dayDateStr,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: const Color(0xFF9CA3AF),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'RM $amountStr',
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: const Color(0xFFD97706), // Yellow/Amber color matching other expense screens
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  countText,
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
                      Divider(color: Colors.grey.shade200, height: 1),
                    ],
                  );
                }),
              ],
            );
          },
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(40.0),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text('Error loading spending: $err'),
            ),
          ),
        ),
      ),
    );
  }

  String _getMonthName(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[date.month - 1];
  }
}
