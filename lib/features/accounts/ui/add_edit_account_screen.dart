import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:decimal/decimal.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/models/account.dart';
import '../../../core/providers/exchange_rates_provider.dart';
import '../../../core/utils/uuid_generator.dart';
import '../providers/accounts_provider.dart';
import '../../shared/ui/bounce_button.dart';
import '../../shared/ui/calculator_keyboard.dart';
import '../../shared/ui/calculator_text_field.dart';
import '../../shared/ui/unsaved_changes_dialog.dart';
import '../../shared/providers/calculator_keyboard_provider.dart';
import '../../../core/utils/expression_evaluator.dart';

class AddEditAccountScreen extends ConsumerStatefulWidget {
  final Account? account;

  const AddEditAccountScreen({super.key, this.account});

  @override
  ConsumerState<AddEditAccountScreen> createState() => _AddEditAccountScreenState();
}

class _AddEditAccountScreenState extends ConsumerState<AddEditAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _balanceController;
  late FocusNode _balanceFocusNode;
  late AccountType _selectedType;
  late String _currency;
  bool _includeInTotal = true;

  late String _initialName;
  late String _initialBalance;
  late AccountType _initialType;
  late String _initialCurrency;
  late bool _initialIncludeInTotal;
  bool _isSavingOrDeleting = false;

  @override
  void initState() {
    super.initState();
    _balanceFocusNode = FocusNode();
    _nameController = TextEditingController(text: widget.account?.name ?? '');
    _balanceController = TextEditingController(
      text: widget.account?.balance.toString() ?? '0.00',
    );
    _selectedType = widget.account?.type ?? AccountType.cash;
    _currency = widget.account?.currency ?? 'MYR';
    _includeInTotal = widget.account?.includeInTotal ?? true;

    _initialName = _nameController.text;
    _initialBalance = _balanceController.text;
    _initialType = _selectedType;
    _initialCurrency = _currency;
    _initialIncludeInTotal = _includeInTotal;

    _nameController.addListener(_onFieldChanged);
    _balanceController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasUnsavedChanges {
    if (_isSavingOrDeleting) return false;
    return _nameController.text != _initialName ||
        _balanceController.text != _initialBalance ||
        _selectedType != _initialType ||
        _currency != _initialCurrency ||
        _includeInTotal != _initialIncludeInTotal;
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
      _isSavingOrDeleting = true;
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_onFieldChanged);
    _balanceController.removeListener(_onFieldChanged);
    _nameController.dispose();
    _balanceController.dispose();
    _balanceFocusNode.dispose();
    super.dispose();
  }

  Color _getTypeColor(AccountType type) {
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

  IconData _getTypeIcon(AccountType type) {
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

  String _getTypeLabel(AccountType type) {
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

  void _showCurrencyPicker() {
    final currencies = ['MYR', 'USD', 'SGD'];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Select Currency',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: currencies.length,
                itemBuilder: (context, i) {
                  final curr = currencies[i];
                  final isSelected = _currency == curr;
                  return ListTile(
                    title: Text(
                      curr == 'MYR' ? 'MYR (RM)' : curr,
                      style: GoogleFonts.outfit(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? const Color(0xFF1968C3) : const Color(0xFF1F2937),
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle_rounded, color: Color(0xFF1968C3))
                        : null,
                    onTap: () {
                      final oldCurrency = _currency;
                      if (oldCurrency != curr) {
                        final rawText = _balanceController.text.trim();
                        final parsed = Decimal.tryParse(rawText) ??
                            (rawText.isNotEmpty ? ExpressionEvaluator.evaluate(rawText) : null);
                        if (parsed != null && parsed != Decimal.zero) {
                          final ratesState =
                              ref.read(exchangeRatesProvider).value ?? ExchangeRatesState.fallback;
                          final converted = ratesState.convert(parsed, oldCurrency, curr);
                          _balanceController.text = converted.toStringAsFixed(2);
                        }
                        setState(() => _currency = curr);
                      }
                      Navigator.pop(context);
                    },
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.account != null;
    final primaryColor = const Color(0xFF1968C3);
    
    final keyboardState = ref.watch(calculatorKeyboardProvider);
    final isKeyboardVisible = keyboardState.isVisible && keyboardState.controller == _balanceController;
    final activeColor = _getTypeColor(_selectedType);
    final displayCurrency = _currency == 'MYR' ? 'RM' : _currency;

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
            leading: IconButton(
              icon: const Icon(Icons.close_rounded, color: Color(0xFF1F2937), size: 24),
              onPressed: () => Navigator.maybePop(context),
            ),
        title: Text(
          isEditing ? 'Edit Account' : 'Add Account',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: const Color(0xFF1F2937),
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, isKeyboardVisible ? 290.0 : 16),
                    child: AutofillGroup(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        // 1. Balance Display Card
                        GestureDetector(
                          onTap: () {
                            _balanceFocusNode.requestFocus();
                          },
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: isKeyboardVisible ? activeColor : Colors.transparent,
                                width: 1.5,
                              ),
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
                                // Currency Selector Pill
                                GestureDetector(
                                  onTap: _showCurrencyPicker,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFEAE6), // Soft peach bg
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: const Color(0xFFFFEAE6)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _currency,
                                          style: GoogleFonts.outfit(
                                            color: const Color(0xFFE26B3D), // Orange text
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: Color(0xFFE26B3D),
                                          size: 16,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Balance',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF9CA3AF),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      '$displayCurrency ',
                                      style: GoogleFonts.outfit(
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF1F2937),
                                      ),
                                    ),
                                    IntrinsicWidth(
                                      child: CalculatorTextField(
                                        controller: _balanceController,
                                        focusNode: _balanceFocusNode,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.outfit(
                                          fontSize: 32,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF1F2937),
                                        ),
                                        decoration: InputDecoration(
                                          border: InputBorder.none,
                                          hintText: '0.00',
                                          hintStyle: GoogleFonts.outfit(color: Colors.grey.shade300),
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                        validator: (val) {
                                          if (val == null || val.trim().isEmpty) return 'Enter balance';
                                          if (Decimal.tryParse(val) == null) return 'Invalid format';
                                          return null;
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 2. Account Name Field
                        Text(
                          'Account Name',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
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
                          child: TextFormField(
                            controller: _nameController,
                            style: GoogleFonts.outfit(fontSize: 14, color: const Color(0xFF1F2937)),
                            autofillHints: const [AutofillHints.name],
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              prefixIcon: const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF4B5563), size: 20),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              hintText: 'e.g., Main Wallet',
                              hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400, fontSize: 13),
                            ),
                            validator: (val) => (val == null || val.trim().isEmpty) ? 'Please enter a name' : null,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 3. Account Type Grid
                        Text(
                          'Account Type',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Column(
                          children: [
                            Row(
                              children: [
                                _buildGridItem(AccountType.cash),
                                const SizedBox(width: 10),
                                _buildGridItem(AccountType.bank),
                                const SizedBox(width: 10),
                                _buildGridItem(AccountType.creditCard),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _buildGridItem(AccountType.eWallet),
                                const SizedBox(width: 10),
                                _buildGridItem(AccountType.savings),
                                const SizedBox(width: 10),
                                _buildGridItem(AccountType.investment),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // 4. Include in Total Balance switcher
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Include in Total Balance',
                                    style: GoogleFonts.outfit(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF1F2937),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Count this account in the overall balance total',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      color: const Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: _includeInTotal,
                              onChanged: (val) => setState(() => _includeInTotal = val),
                              activeThumbColor: Colors.white,
                              activeTrackColor: primaryColor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Buttons fixed
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BounceButton(
                    onTap: _save,
                    child: Container(
                      width: double.infinity,
                      height: 54,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withValues(alpha: 0.3),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        isEditing ? 'Update Account' : 'Add Account',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  if (isEditing) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _delete,
                      child: Text(
                        'Delete Account',
                        style: GoogleFonts.outfit(
                          color: const Color(0xFFEF4444),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const CalculatorKeyboard(),
      ],
    ),
  ),
),
),
);
}

  Widget _buildGridItem(AccountType type) {
    final isSelected = _selectedType == type;
    final color = _getTypeColor(type);
    final icon = _getTypeIcon(type);
    final label = _getTypeLabel(type);

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedType = type),
        child: Container(
          height: 88,
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : color,
                size: 24,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: GoogleFonts.outfit(
                  color: isSelected ? Colors.white : const Color(0xFF6B7280),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _save() {
    // Evaluate balance math expression first
    final balanceText = _balanceController.text.trim();
    if (balanceText.isNotEmpty) {
      final result = ExpressionEvaluator.evaluate(balanceText);
      final doubleVal = result.toDouble();
      if (doubleVal == doubleVal.toInt().toDouble()) {
        _balanceController.text = doubleVal.toInt().toString();
      } else {
        _balanceController.text = doubleVal.toStringAsFixed(2);
      }
    }

    if (_formKey.currentState!.validate()) {
      final account = Account(
        id: widget.account?.id ?? UuidGenerator.generate(),
        name: _nameController.text.trim(),
        type: _selectedType,
        balance: Decimal.parse(_balanceController.text),
        currency: _currency,
        includeInTotal: _includeInTotal,
      );

      if (widget.account != null) {
        ref.read(accountsProvider.notifier).updateAccount(account);
      } else {
        ref.read(accountsProvider.notifier).addAccount(account);
      }

      HapticFeedback.lightImpact();
      _isSavingOrDeleting = true;
      Navigator.pop(context);
    }
  }

  void _delete() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Delete Account',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to delete this account?',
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
              ref.read(accountsProvider.notifier).deleteAccount(widget.account!.id);
              _isSavingOrDeleting = true;
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back from screen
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
}
