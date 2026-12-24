import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/social_debt.dart';
import '../../../core/utils/currency_converter.dart';
import '../providers/debt_provider.dart';
import '../services/reminder_service.dart';

class SplitBillDetailsScreen extends ConsumerStatefulWidget {
  final BillSplit split;

  const SplitBillDetailsScreen({
    super.key,
    required this.split,
  });

  @override
  ConsumerState<SplitBillDetailsScreen> createState() => _SplitBillDetailsScreenState();
}

class _SplitBillDetailsScreenState extends ConsumerState<SplitBillDetailsScreen> {
  String _formatDate(DateTime date) {
    final List<String> monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${monthNames[date.month - 1]} ${date.year}';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour;
    final minute = date.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final formattedHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final minuteStr = minute.toString().padLeft(2, '0');
    return '$formattedHour:$minuteStr $period';
  }

  Future<void> _toggleDebtorPaidStatus(Debtor debtor) async {
    final newStatus = !debtor.isPaid;
    await ref.read(allDebtorsProvider.notifier).markAsPaid(debtor.id, newStatus);
    ref.invalidate(debtorsForSplitProvider(widget.split.id));
    ref.invalidate(billSplitsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final debtorsAsync = ref.watch(debtorsForSplitProvider(widget.split.id));
    const primaryColor = Color(0xFF1968C3);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F4F6),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1F2937), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Split Details',
          style: GoogleFonts.outfit(
            color: const Color(0xFF1F2937),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: debtorsAsync.when(
          data: (debtors) {
            final splitType = debtors.isEmpty
                ? 'Split Bill'
                : (debtors.every((d) => d.amount == debtors.first.amount)
                    ? 'Split Equally'
                    : 'Custom Amount');

            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              children: [
                // Header Description Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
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
                  child: Column(
                    children: [
                      Container(
                        height: 56,
                        width: 56,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.restaurant_menu_rounded,
                          color: Color(0xFF10B981),
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.split.description,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const DashedDivider(height: 1, color: Color(0xFFE5E7EB)),
                      const SizedBox(height: 20),
                      _buildDetailRow('Event Type', splitType),
                      const SizedBox(height: 14),
                      _buildDetailRow('Date', _formatDate(widget.split.createdAt)),
                      const SizedBox(height: 14),
                      _buildDetailRow('Time', _formatTime(widget.split.createdAt)),
                      const SizedBox(height: 14),
                      _buildDetailRow(
                        'Total Amount',
                        'RM ${CurrencyConverter.format(widget.split.totalAmount)}',
                        isBold: true,
                        valueColor: const Color(0xFF1F2937),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Debtors Section Header
                Text(
                  'DEBTORS & SPLITS',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF9CA3AF),
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 10),

                // Debtors List Container
                if (debtors.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Center(
                      child: Text(
                        'No debtors linked to this split.',
                        style: GoogleFonts.outfit(
                          color: const Color(0xFF9CA3AF),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  )
                else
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
                      itemCount: debtors.length,
                      separatorBuilder: (context, index) => Divider(
                        color: Colors.grey.shade100,
                        height: 1,
                        indent: 56,
                      ),
                      itemBuilder: (context, index) {
                        final debtor = debtors[index];
                        return _buildDebtorRow(context, debtor);
                      },
                    ),
                  ),
              ],
            );
          },
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: CircularProgressIndicator(color: primaryColor),
            ),
          ),
          error: (err, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'Failed to load details.',
                style: GoogleFonts.outfit(
                  color: const Color(0xFFEF4444),
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isBold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 14,
            color: const Color(0xFF6B7280),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: valueColor ?? const Color(0xFF374151),
          ),
        ),
      ],
    );
  }

  Widget _buildDebtorRow(BuildContext context, Debtor debtor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        children: [
          // Checkbox Status Icon
          GestureDetector(
            onTap: () => _toggleDebtorPaidStatus(debtor),
            child: Icon(
              debtor.isPaid ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: debtor.isPaid ? const Color(0xFF10B981) : const Color(0xFF9CA3AF),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          // Name and Status text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  debtor.name,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: debtor.isPaid ? const Color(0xFF9CA3AF) : const Color(0xFF1F2937),
                    decoration: debtor.isPaid ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  debtor.isPaid ? 'Paid' : 'Pending',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: debtor.isPaid ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),
          ),
          // Actions: WhatsApp & Telegram quick reminders (only if pending)
          if (!debtor.isPaid) ...[
            GestureDetector(
              onTap: () => ReminderService.sendWhatsAppReminder(debtor, widget.split.description),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: Color(0xFF15803D),
                  size: 16,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => ReminderService.sendTelegramReminder(debtor, widget.split.description),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: Color(0xFF1D4ED8),
                  size: 16,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          // Amount Owed
          Text(
            'RM ${CurrencyConverter.format(debtor.amount)}',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: debtor.isPaid ? const Color(0xFF9CA3AF) : const Color(0xFFEF4444),
              decoration: debtor.isPaid ? TextDecoration.lineThrough : null,
            ),
          ),
        ],
      ),
    );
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
