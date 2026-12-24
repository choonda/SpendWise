import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:decimal/decimal.dart';
import '../../../core/models/social_debt.dart';
import '../../../core/utils/uuid_generator.dart';
import '../providers/debt_provider.dart';
import '../../shared/ui/bounce_button.dart';
import '../../shared/ui/calculator_keyboard.dart';
import '../../shared/ui/calculator_text_field.dart';
import '../../shared/ui/unsaved_changes_dialog.dart';
import '../../shared/providers/calculator_keyboard_provider.dart';
import '../../../core/utils/expression_evaluator.dart';

enum SplitMode { equal, custom }

class CreateSplitBillScreen extends ConsumerStatefulWidget {
  const CreateSplitBillScreen({super.key});

  @override
  ConsumerState<CreateSplitBillScreen> createState() => _CreateSplitBillScreenState();
}

class _CreateSplitBillScreenState extends ConsumerState<CreateSplitBillScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _totalAmountController = TextEditingController();
  final List<TextEditingController> _friendControllers = [TextEditingController()];
  final List<TextEditingController> _amountControllers = [TextEditingController()];

  SplitMode _splitMode = SplitMode.equal;
  bool _includeMyself = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _descriptionController.addListener(_onAmountTextChanged);
    _totalAmountController.addListener(_onAmountTextChanged);
    for (final controller in _friendControllers) {
      controller.addListener(_onAmountTextChanged);
    }
    for (final controller in _amountControllers) {
      controller.addListener(_onAmountTextChanged);
    }
  }

  void _onAmountTextChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  bool get _hasUnsavedChanges {
    if (_isSaving) return false;
    if (_descriptionController.text.trim().isNotEmpty) return true;
    if (_totalAmountController.text.trim().isNotEmpty) return true;
    if (_splitMode != SplitMode.equal || !_includeMyself) return true;
    if (_friendControllers.length > 1) return true;
    if (_friendControllers.any((c) => c.text.trim().isNotEmpty)) return true;
    if (_amountControllers.any((c) => c.text.trim().isNotEmpty)) return true;
    return false;
  }

  void _dismissKeyboards() {
    FocusScope.of(context).unfocus();
    ref.read(calculatorKeyboardProvider.notifier).unregister();
  }

  Future<void> _handlePopInvoked(bool didPop, Object? result) async {
    if (didPop) return;
    _dismissKeyboards();
    final shouldDiscard = await showDiscardChangesDialog(context);
    if (shouldDiscard && mounted) {
      _isSaving = true;
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _descriptionController.removeListener(_onAmountTextChanged);
    _descriptionController.dispose();
    _totalAmountController.removeListener(_onAmountTextChanged);
    _totalAmountController.dispose();
    for (var controller in _friendControllers) {
      controller.removeListener(_onAmountTextChanged);
      controller.dispose();
    }
    for (var controller in _amountControllers) {
      controller.removeListener(_onAmountTextChanged);
      controller.dispose();
    }
    super.dispose();
  }

  void _addFriend() {
    setState(() {
      _friendControllers.add(TextEditingController()..addListener(_onAmountTextChanged));
      final amountCtrl = TextEditingController()..addListener(_onAmountTextChanged);
      _amountControllers.add(amountCtrl);
    });
  }

  void _removeFriend(int index) {
    setState(() {
      _friendControllers[index].removeListener(_onAmountTextChanged);
      _friendControllers[index].dispose();
      _friendControllers.removeAt(index);
      _amountControllers[index].removeListener(_onAmountTextChanged);
      _amountControllers[index].dispose();
      _amountControllers.removeAt(index);
    });
  }

  Decimal get _customTotal {
    Decimal sum = Decimal.zero;
    for (var controller in _amountControllers) {
      final raw = controller.text.trim();
      if (raw.isEmpty) continue;
      final parsed = Decimal.tryParse(raw) ?? ExpressionEvaluator.evaluate(raw);
      if (parsed > Decimal.zero) {
        sum += parsed;
      }
    }
    return sum;
  }

  Decimal get _equalSharePreview {
    final raw = _totalAmountController.text.trim();
    if (raw.isEmpty) return Decimal.zero;
    final total = Decimal.tryParse(raw) ?? ExpressionEvaluator.evaluate(raw);
    if (total <= Decimal.zero) return Decimal.zero;
    final divisor = _includeMyself ? _friendControllers.length + 1 : _friendControllers.length;
    if (divisor <= 0) return Decimal.zero;
    return (total / Decimal.fromInt(divisor)).toDecimal(scaleOnInfinitePrecision: 2);
  }

  @override
  Widget build(BuildContext context) {
    final keyboardState = ref.watch(calculatorKeyboardProvider);
    final isKeyboardVisible = keyboardState.isVisible;

    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: _handlePopInvoked,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _dismissKeyboards,
        child: Scaffold(
          backgroundColor: const Color(0xFFF3F4F6),
          appBar: AppBar(
            backgroundColor: const Color(0xFFF3F4F6),
            elevation: 0,
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1F2937), size: 18),
              onPressed: () => Navigator.maybePop(context),
            ),
        title: Text(
          'New Split Bill',
          style: GoogleFonts.outfit(
            color: const Color(0xFF1F2937),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            AutofillGroup(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                  children: [
                    // Split Mode Toggle
                    _buildModeToggle(),
                const SizedBox(height: 20),

                // Banner/Instruction Card
                _buildBannerCard(),
                const SizedBox(height: 20),

                // Form Section Header
                Text(
                  'SPLIT DETAILS',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF9CA3AF),
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 10),

                // Main Form Card (Description & conditionally Total Amount)
                _buildDetailsCard(),
                const SizedBox(height: 24),

                // Friends Section Header
                _buildFriendsSectionHeader(),
                const SizedBox(height: 8),

                // Friends Fields Container/List
                _buildFriendsCard(),

                // Custom mode live total summary
                if (_splitMode == SplitMode.custom) ...[
                  const SizedBox(height: 16),
                  _buildCustomTotalSummary(),
                ],
                const SizedBox(height: 40),

                // Submit Button
                _buildSubmitButton(),
                if (isKeyboardVisible) const SizedBox(height: 290.0) else const SizedBox(height: 40),
              ],
            ),
          ),
        ),
        const CalculatorKeyboard(),
      ],
    ),
  ),
),
),
);
}

  // ─── Split Mode Toggle ───────────────────────────────────────────────

  Widget _buildModeToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _splitMode = SplitMode.equal),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: _splitMode == SplitMode.equal
                      ? const Color(0xFF1968C3)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.call_split_rounded,
                      size: 18,
                      color: _splitMode == SplitMode.equal
                          ? Colors.white
                          : const Color(0xFF6B7280),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Split Equally',
                      style: GoogleFonts.outfit(
                        color: _splitMode == SplitMode.equal
                            ? Colors.white
                            : const Color(0xFF6B7280),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _splitMode = SplitMode.custom),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: _splitMode == SplitMode.custom
                      ? const Color(0xFF1968C3)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 18,
                      color: _splitMode == SplitMode.custom
                          ? Colors.white
                          : const Color(0xFF6B7280),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Custom Amounts',
                      style: GoogleFonts.outfit(
                        color: _splitMode == SplitMode.custom
                            ? Colors.white
                            : const Color(0xFF6B7280),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Banner Card ─────────────────────────────────────────────────────

  Widget _buildBannerCard() {
    final isEqual = _splitMode == SplitMode.equal;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF1968C3).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isEqual ? Icons.receipt_long_rounded : Icons.tune_rounded,
              color: const Color(0xFF1968C3),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEqual ? 'Divide Expenses Equally' : 'Custom Split Amounts',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isEqual
                      ? 'Add a description, total bill amount, and specify friends to split the bill.'
                      : 'Add a description and specify a custom amount each friend owes.',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: const Color(0xFF6B7280),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Details Card (Description + conditionally Total Amount) ────────

  Widget _buildDetailsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Description
          Text(
            'Description',
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF4B5563),
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _descriptionController,
            style: GoogleFonts.outfit(fontSize: 15, color: const Color(0xFF1F2937)),
            decoration: InputDecoration(
              hintText: 'e.g. Dinner with friends',
              hintStyle: GoogleFonts.outfit(color: const Color(0xFF9CA3AF), fontSize: 14),
              filled: true,
              fillColor: const Color(0xFFF9FAFB),
              prefixIcon: const Icon(Icons.description_outlined, color: Color(0xFF9CA3AF), size: 20),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFF1968C3), width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
            autofillHints: const [AutofillHints.name],
            restorationId: 'split_description_field',
            validator: (val) => val == null || val.trim().isEmpty ? 'Enter description' : null,
          ),

          // Total Amount — only in Equal mode
          if (_splitMode == SplitMode.equal) ...[
            const SizedBox(height: 20),
            Text(
              'Total Bill Amount',
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF4B5563),
              ),
            ),
            const SizedBox(height: 8),
            CalculatorTextField(
              controller: _totalAmountController,
              style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1F2937)),
              decoration: InputDecoration(
                hintText: '0.00',
                hintStyle: GoogleFonts.outfit(color: const Color(0xFF9CA3AF), fontSize: 15),
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
                prefixIcon: Container(
                  width: 65,
                  alignment: Alignment.center,
                  child: Text(
                    'MYR',
                    style: GoogleFonts.outfit(
                      color: const Color(0xFF1968C3),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Enter valid amount';
                final parsed = Decimal.tryParse(val.trim());
                if (parsed == null || parsed <= Decimal.zero) {
                  return 'Amount must be greater than 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // Include myself toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Include myself in split',
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _includeMyself
                            ? 'Divided by ${_friendControllers.length + 1} people (you + ${_friendControllers.length} ${_friendControllers.length == 1 ? 'friend' : 'friends'})'
                            : 'Divided by ${_friendControllers.length} ${_friendControllers.length == 1 ? 'friend' : 'friends'} only',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _includeMyself,
                  onChanged: (val) => setState(() => _includeMyself = val),
                  activeThumbColor: Colors.white,
                  activeTrackColor: const Color(0xFF1968C3),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Live share preview
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF1968C3).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Each friend owes',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF4B5563),
                    ),
                  ),
                  Text(
                    'RM ${_equalSharePreview.toStringAsFixed(2)}',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1968C3),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Friends Section Header ──────────────────────────────────────────

  Widget _buildFriendsSectionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'FRIENDS TO SPLIT WITH',
          style: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF9CA3AF),
            letterSpacing: 1.0,
          ),
        ),
        TextButton.icon(
          onPressed: _addFriend,
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 16, color: Color(0xFF1968C3)),
          label: Text(
            'Add Friend',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1968C3),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Friends Card ────────────────────────────────────────────────────

  Widget _buildFriendsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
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
          ..._friendControllers.asMap().entries.map((entry) {
            final index = entry.key;
            final controller = entry.value;

            return Padding(
              padding: EdgeInsets.only(bottom: index == _friendControllers.length - 1 ? 0.0 : 16.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      // Circular index pill
                      Container(
                        height: 36,
                        width: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1968C3).withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${index + 1}',
                          style: GoogleFonts.outfit(
                            color: const Color(0xFF1968C3),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Name Text Field
                      Expanded(
                        child: TextFormField(
                          controller: controller,
                          style: GoogleFonts.outfit(fontSize: 15, color: const Color(0xFF1F2937)),
                          decoration: InputDecoration(
                            hintText: 'Friend\'s name',
                            hintStyle: GoogleFonts.outfit(color: const Color(0xFF9CA3AF), fontSize: 14),
                            filled: true,
                            fillColor: const Color(0xFFF9FAFB),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFF1968C3), width: 1.5),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          autofillHints: const [AutofillHints.name],
                          restorationId: 'friend_${index}_field',
                          validator: (val) => val == null || val.trim().isEmpty ? 'Enter name' : null,
                        ),
                      ),
                      // Remove button
                      if (_friendControllers.length > 1) ...[
                        const SizedBox(width: 8),
                        Container(
                          height: 40,
                          width: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 20),
                            onPressed: () => _removeFriend(index),
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Per-friend amount field (Custom mode only)
                  if (_splitMode == SplitMode.custom) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(left: 48.0), // Align with name field (36 pill + 12 gap)
                      child: CalculatorTextField(
                        controller: _amountControllers[index],
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1F2937),
                        ),
                        onChanged: (_) => setState(() {}), // Trigger rebuild for live total
                        decoration: InputDecoration(
                          hintText: '0.00',
                          hintStyle: GoogleFonts.outfit(color: const Color(0xFF9CA3AF), fontSize: 13),
                          filled: true,
                          fillColor: const Color(0xFFF9FAFB),
                          prefixIcon: Container(
                            width: 50,
                            alignment: Alignment.center,
                            child: Text(
                              'RM',
                              style: GoogleFonts.outfit(
                                color: const Color(0xFF1968C3),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                        validator: (val) {
                          if (_splitMode == SplitMode.custom) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Enter valid amount';
                            }
                            final parsed = Decimal.tryParse(val.trim());
                            if (parsed == null || parsed <= Decimal.zero) {
                              return 'Amount must be greater than 0';
                            }
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ─── Custom Total Summary ────────────────────────────────────────────

  Widget _buildCustomTotalSummary() {
    final total = _customTotal;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF1968C3).withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1968C3).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.calculate_outlined,
                  color: Color(0xFF1968C3),
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Total Amount',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF4B5563),
                ),
              ),
            ],
          ),
          Text(
            'RM ${total.toStringAsFixed(2)}',
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1968C3),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Submit Button ───────────────────────────────────────────────────

  Widget _buildSubmitButton() {
    return BounceButton(
      onTap: _save,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: const Color(0xFF1968C3),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1968C3).withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _splitMode == SplitMode.equal ? Icons.call_split_rounded : Icons.tune_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              _splitMode == SplitMode.equal ? 'Split Bill Equally' : 'Create Custom Split',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Save Logic ──────────────────────────────────────────────────────

  Future<void> _save() async {
    // Evaluate expressions first
    if (_splitMode == SplitMode.equal) {
      final totalText = _totalAmountController.text.trim();
      if (totalText.isNotEmpty) {
        final result = ExpressionEvaluator.evaluate(totalText);
        final doubleVal = result.toDouble();
        if (doubleVal == doubleVal.toInt().toDouble()) {
          _totalAmountController.text = doubleVal.toInt().toString();
        } else {
          _totalAmountController.text = doubleVal.toStringAsFixed(2);
        }
      }
    } else {
      for (var controller in _amountControllers) {
        final amtText = controller.text.trim();
        if (amtText.isNotEmpty) {
          final result = ExpressionEvaluator.evaluate(amtText);
          final doubleVal = result.toDouble();
          if (doubleVal == doubleVal.toInt().toDouble()) {
            controller.text = doubleVal.toInt().toString();
          } else {
            controller.text = doubleVal.toStringAsFixed(2);
          }
        }
      }
    }

    if (_formKey.currentState!.validate()) {
      final splitId = UuidGenerator.generate();
      final description = _descriptionController.text.trim();

      if (_splitMode == SplitMode.equal) {
        // Equal mode: divide total by number of people (optionally including self)
        final totalAmount = Decimal.parse(_totalAmountController.text.trim());
        final divisor = _includeMyself ? _friendControllers.length + 1 : _friendControllers.length;
        final share = (totalAmount / Decimal.fromInt(divisor)).toDecimal(scaleOnInfinitePrecision: 2);

        final split = BillSplit(
          id: splitId,
          totalAmount: totalAmount,
          description: description,
          createdAt: DateTime.now(),
        );

        final debtors = _friendControllers.map((c) => Debtor(
          id: UuidGenerator.generate(),
          billSplitId: splitId,
          name: c.text.trim(),
          amount: share,
        )).toList();

        await ref.read(billSplitsProvider.notifier).createSplit(split, debtors);
      } else {
        // Custom mode: each friend has their own amount, total = sum
        final totalAmount = _customTotal;

        final split = BillSplit(
          id: splitId,
          totalAmount: totalAmount,
          description: description,
          createdAt: DateTime.now(),
        );

        final debtors = <Debtor>[];
        for (int i = 0; i < _friendControllers.length; i++) {
          debtors.add(Debtor(
            id: UuidGenerator.generate(),
            billSplitId: splitId,
            name: _friendControllers[i].text.trim(),
            amount: Decimal.parse(_amountControllers[i].text.trim()),
          ));
        }

        await ref.read(billSplitsProvider.notifier).createSplit(split, debtors);
      }

      HapticFeedback.lightImpact();
      _isSaving = true;
      if (!mounted) return;
      Navigator.pop(context);
    }
  }
}
