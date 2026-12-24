import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/calculator_keyboard_provider.dart';
import 'bounce_button.dart';

class CalculatorKeyboard extends ConsumerWidget {
  const CalculatorKeyboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(calculatorKeyboardProvider);
    final notifier = ref.read(calculatorKeyboardProvider.notifier);

    // Height of the keyboard
    const double keyboardHeight = 290.0;

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      left: 0,
      right: 0,
      bottom: state.isVisible ? 0 : -keyboardHeight,
      child: Container(
        height: keyboardHeight,
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6), // App background grey
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // Top drag indicator / close button row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Calculator Keyboard',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF9CA3AF),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      state.focusNode?.unfocus();
                      notifier.unregister();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Hide',
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF4B5563),
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.keyboard_hide_rounded, size: 12, color: Color(0xFF4B5563)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Rows of buttons
              Expanded(
                child: Column(
                  children: [
                    // Row 1: 7, 8, 9, /
                    Expanded(
                      child: Row(
                        children: [
                          _buildNumKey('7', notifier),
                          _buildNumKey('8', notifier),
                          _buildNumKey('9', notifier),
                          _buildOpKey('/', notifier),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Row 2: 4, 5, 6, *
                    Expanded(
                      child: Row(
                        children: [
                          _buildNumKey('4', notifier),
                          _buildNumKey('5', notifier),
                          _buildNumKey('6', notifier),
                          _buildOpKey('*', notifier),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Row 3: 1, 2, 3, -
                    Expanded(
                      child: Row(
                        children: [
                          _buildNumKey('1', notifier),
                          _buildNumKey('2', notifier),
                          _buildNumKey('3', notifier),
                          _buildOpKey('-', notifier),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Row 4: C, 0, ., +
                    Expanded(
                      child: Row(
                        children: [
                          _buildActionKey('C', const Color(0xFFFEE2E2), const Color(0xFFDC2626), () => notifier.clear()),
                          _buildNumKey('0', notifier),
                          _buildNumKey('.', notifier),
                          _buildOpKey('+', notifier),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Row 5: Backspace, =, Done
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: BounceButton(
                              onTap: () => notifier.backspace(),
                              child: Container(
                                height: double.infinity,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: const Color(0xFFE5E7EB)),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.backspace_outlined,
                                  color: Color(0xFF4B5563),
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: BounceButton(
                              onTap: () => notifier.evaluate(),
                              child: Container(
                                height: double.infinity,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE0F2FE),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: const Color(0xFFBAE6FD)),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '=',
                                  style: GoogleFonts.outfit(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: BounceButton(
                              onTap: () {
                                // Evaluate first to resolve any pending operations before closing
                                notifier.evaluate();
                                state.focusNode?.unfocus();
                                notifier.unregister();
                              },
                              child: Container(
                                height: double.infinity,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1968C3),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF1968C3).withValues(alpha: 0.2),
                                      blurRadius: 6,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Done',
                                  style: GoogleFonts.outfit(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumKey(String value, CalculatorKeyboardNotifier notifier) {
    return Expanded(
      child: BounceButton(
        onTap: () => notifier.append(value),
        child: Container(
          height: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          alignment: Alignment.center,
          child: Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOpKey(String op, CalculatorKeyboardNotifier notifier) {
    return Expanded(
      child: BounceButton(
        onTap: () => notifier.append(op),
        child: Container(
          height: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          alignment: Alignment.center,
          child: Text(
            op,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1968C3),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionKey(String label, Color bgColor, Color fgColor, VoidCallback onTap) {
    return Expanded(
      child: BounceButton(
        onTap: onTap,
        child: Container(
          height: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: bgColor.withValues(alpha: 0.1)),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: fgColor,
            ),
          ),
        ),
      ),
    );
  }
}
