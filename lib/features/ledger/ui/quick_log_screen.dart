import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:decimal/decimal.dart';

import '../../../core/models/account.dart';
import '../../../core/models/transaction.dart';
import '../../../core/utils/currency_converter.dart';
import '../../../core/utils/uuid_generator.dart';
import '../../../core/utils/expression_evaluator.dart';
import '../../accounts/providers/accounts_provider.dart';
import '../providers/transactions_provider.dart';
import '../providers/categories_provider.dart';
import 'edit_categories_screen.dart';
import '../../shared/ui/bounce_button.dart';
import '../../shared/ui/calculator_keyboard.dart';
import '../../shared/ui/calculator_text_field.dart';
import '../../shared/ui/unsaved_changes_dialog.dart';
import '../../shared/providers/calculator_keyboard_provider.dart';

class QuickLogScreen extends ConsumerStatefulWidget {
  final DateTime? initialDate;
  final Transaction? transactionToEdit;

  const QuickLogScreen({
    super.key,
    this.initialDate,
    this.transactionToEdit,
  });

  @override
  ConsumerState<QuickLogScreen> createState() => _QuickLogScreenState();
}

class _QuickLogScreenState extends ConsumerState<QuickLogScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _amountController;
  late TextEditingController _toAmountController;
  late TextEditingController _noteController;
  late FocusNode _amountFocusNode;
  late FocusNode _toAmountFocusNode;
  TransactionType _selectedType = TransactionType.expense;
  String? _selectedAccountId;
  String? _selectedToAccountId;
  String? _selectedCategory;
  
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  late String _initialAmount;
  late String _initialToAmount;
  late String _initialNote;
  late TransactionType _initialType;
  String? _initialAccountId;
  String? _initialToAccountId;
  String? _initialCategory;
  late DateTime _initialDate;
  late TimeOfDay _initialTime;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _amountFocusNode = FocusNode();
    _toAmountFocusNode = FocusNode();
    final editTx = widget.transactionToEdit;
    if (editTx != null) {
      _amountController = TextEditingController(text: editTx.amount.toString());
      _toAmountController = TextEditingController(text: editTx.toAmount?.toString() ?? '');
      _noteController = TextEditingController(text: editTx.note ?? '');
      _selectedType = editTx.type;
      _selectedAccountId = editTx.accountId;
      _selectedToAccountId = editTx.toAccountId;
      _selectedCategory = editTx.category;
      _selectedDate = editTx.createdAt;
      _selectedTime = TimeOfDay.fromDateTime(editTx.createdAt);
    } else {
      _amountController = TextEditingController();
      _toAmountController = TextEditingController();
      _noteController = TextEditingController();
      _selectedType = TransactionType.expense;
      _selectedCategory = null;
      _selectedDate = widget.initialDate ?? DateTime.now();
      _selectedTime = TimeOfDay.now();
    }

    _initialAmount = _amountController.text;
    _initialToAmount = _toAmountController.text;
    _initialNote = _noteController.text;
    _initialType = _selectedType;
    _initialAccountId = _selectedAccountId;
    _initialToAccountId = _selectedToAccountId;
    _initialCategory = _selectedCategory;
    _initialDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    _initialTime = _selectedTime;

    _amountController.addListener(_onFieldChanged);
    _toAmountController.addListener(_onFieldChanged);
    _noteController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasUnsavedChanges {
    if (_isSaving) return false;
    final currentDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    return _amountController.text != _initialAmount ||
        _toAmountController.text != _initialToAmount ||
        _noteController.text != _initialNote ||
        _selectedType != _initialType ||
        _selectedAccountId != _initialAccountId ||
        _selectedToAccountId != _initialToAccountId ||
        _selectedCategory != _initialCategory ||
        currentDate != _initialDate ||
        _selectedTime.hour != _initialTime.hour ||
        _selectedTime.minute != _initialTime.minute;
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
    _amountController.removeListener(_onFieldChanged);
    _toAmountController.removeListener(_onFieldChanged);
    _noteController.removeListener(_onFieldChanged);
    _amountController.dispose();
    _toAmountController.dispose();
    _noteController.dispose();
    _amountFocusNode.dispose();
    _toAmountFocusNode.dispose();
    super.dispose();
  }

  Color _getActiveColor() {
    switch (_selectedType) {
      case TransactionType.income:
        return const Color(0xFF05B37D); // Emerald Green
      case TransactionType.expense:
        return const Color(0xFFF59E0B); // Yellow/Amber
      case TransactionType.transfer:
        return const Color(0xFF1968C3); // Brand Primary Blue
    }
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: _getActiveColor(),
              onPrimary: Colors.white,
              onSurface: const Color(0xFF1F2937),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: _getActiveColor(),
              onPrimary: Colors.white,
              onSurface: const Color(0xFF1F2937),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  void _showAllCategoriesSheet(List<CategoryItem> categories) {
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
                'Select Category',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: categories.length,
                  itemBuilder: (context, i) {
                    final cat = categories[i];
                    final isSelected = _selectedCategory == cat.name;
                    return ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: cat.backgroundColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(cat.icon, color: cat.foregroundColor, size: 18),
                      ),
                      title: Text(
                        cat.name,
                        style: GoogleFonts.outfit(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? cat.foregroundColor : const Color(0xFF1F2937),
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(Icons.check_circle_rounded, color: cat.foregroundColor)
                          : null,
                      onTap: () {
                        setState(() => _selectedCategory = cat.name);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider);
    final allCategories = ref.watch(categoriesProvider);
    final accountsList = accountsAsync.value ?? <Account>[];

    // Resolve selected From/To accounts & currencies
    if (_selectedAccountId == null && accountsList.isNotEmpty) {
      _selectedAccountId = accountsList.first.id;
      _initialAccountId ??= _selectedAccountId;
    }
    if (_selectedType == TransactionType.transfer && accountsList.length >= 2) {
      final hasValidTo = _selectedToAccountId != null &&
          _selectedToAccountId != _selectedAccountId &&
          accountsList.any((a) => a.id == _selectedToAccountId);
      if (!hasValidTo) {
        final other = accountsList.where((a) => a.id != _selectedAccountId);
        _selectedToAccountId = other.isNotEmpty ? other.first.id : null;
      }
    }

    Account? fromAccount;
    Account? toAccount;
    for (final acc in accountsList) {
      if (acc.id == _selectedAccountId) fromAccount = acc;
      if (acc.id == _selectedToAccountId) toAccount = acc;
    }
    final fromCurrency = fromAccount?.currency ?? 'MYR';
    final toCurrency = toAccount?.currency ?? fromCurrency;
    final isCrossCurrencyTransfer = _selectedType == TransactionType.transfer &&
        fromAccount != null &&
        toAccount != null &&
        fromCurrency.toUpperCase() != toCurrency.toUpperCase();

    final keyboardState = ref.watch(calculatorKeyboardProvider);
    final isAmountKeyboardVisible =
        keyboardState.isVisible && keyboardState.controller == _amountController;
    final isToAmountKeyboardVisible =
        keyboardState.isVisible && keyboardState.controller == _toAmountController;
    final isKeyboardVisible = isAmountKeyboardVisible || isToAmountKeyboardVisible;
    
    final activeColor = _getActiveColor();
    final typeName = _selectedType == TransactionType.expense
        ? 'EXPENSE'
        : _selectedType == TransactionType.income
            ? 'INCOME'
            : 'TRANSFER';
            
    final filteredCategories = allCategories.where((c) => c.type == typeName).toList();

    // Dynamically keep selected category synced with available categories
    if (_selectedType != TransactionType.transfer && filteredCategories.isNotEmpty) {
      final hasMatch = _selectedCategory != null &&
          filteredCategories.any((c) => c.name == _selectedCategory);
      if (!hasMatch) {
        _selectedCategory = filteredCategories.first.name;
        _initialCategory ??= _selectedCategory;
      }
    }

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
          widget.transactionToEdit != null ? 'Edit Transaction' : 'Add Transaction',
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
                        // 1. Transaction Type Selector Tabs
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(child: _buildTypeTab(TransactionType.income, 'Income', const Color(0xFF05B37D))),
                              Expanded(child: _buildTypeTab(TransactionType.expense, 'Expense', const Color(0xFFF59E0B))),
                              Expanded(child: _buildTypeTab(TransactionType.transfer, 'Transfer', const Color(0xFF1968C3))),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 2. Amount Card
                        GestureDetector(
                          onTap: () {
                            _amountFocusNode.requestFocus();
                          },
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: isAmountKeyboardVisible ? activeColor : Colors.transparent,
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
                                Text(
                                  isCrossCurrencyTransfer ? 'Transfer Amount ($fromCurrency)' : 'Amount',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF9CA3AF),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${CurrencyConverter.symbol(fromCurrency)} ',
                                      style: GoogleFonts.outfit(
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF1F2937),
                                      ),
                                    ),
                                    IntrinsicWidth(
                                      child: CalculatorTextField(
                                        controller: _amountController,
                                        focusNode: _amountFocusNode,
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
                                          if (val == null || val.trim().isEmpty) return 'Enter amount';
                                          final parsed = Decimal.tryParse(val.trim());
                                          if (parsed == null) return 'Invalid format';
                                          if (parsed <= Decimal.zero) return 'Amount must be greater than 0';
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
                        if (isCrossCurrencyTransfer) ...[
                          const SizedBox(height: 14),
                          GestureDetector(
                            onTap: () {
                              _toAmountFocusNode.requestFocus();
                            },
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: isToAmountKeyboardVisible ? activeColor : Colors.transparent,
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
                                  Text(
                                    'Receive Amount ($toCurrency)',
                                    style: GoogleFonts.outfit(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF9CA3AF),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        '${CurrencyConverter.symbol(toCurrency)} ',
                                        style: GoogleFonts.outfit(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF1F2937),
                                        ),
                                      ),
                                      IntrinsicWidth(
                                        child: CalculatorTextField(
                                          controller: _toAmountController,
                                          focusNode: _toAmountFocusNode,
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.outfit(
                                            fontSize: 28,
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
                                            if (!isCrossCurrencyTransfer) return null;
                                            if (val == null || val.trim().isEmpty) {
                                              return 'Enter receive amount';
                                            }
                                            final parsed = Decimal.tryParse(val.trim());
                                            if (parsed == null) return 'Invalid format';
                                            if (parsed <= Decimal.zero) {
                                              return 'Amount must be greater than 0';
                                            }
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
                        ],
                        const SizedBox(height: 24),

                        // 3. Account Section (From Account + To Account for Transfer)
                        Text(
                          _selectedType == TransactionType.transfer ? 'From Account' : 'Account',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 10),
                        accountsAsync.when(
                          data: (accounts) {
                            if (accounts.isEmpty) {
                              return Text('No accounts. Create one first.', style: GoogleFonts.outfit(color: Colors.red));
                            }
                            
                            // Auto-select first account if null
                            if (_selectedAccountId == null && accounts.isNotEmpty) {
                              _selectedAccountId = accounts.first.id;
                            }

                            // Auto-select a different destination account for transfers
                            if (_selectedType == TransactionType.transfer) {
                              final hasValidTo = _selectedToAccountId != null &&
                                  _selectedToAccountId != _selectedAccountId &&
                                  accounts.any((a) => a.id == _selectedToAccountId);
                              if (!hasValidTo) {
                                final other = accounts.where((a) => a.id != _selectedAccountId);
                                _selectedToAccountId = other.isNotEmpty ? other.first.id : null;
                              }
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: accounts.map((acc) {
                                    final isSelected = _selectedAccountId == acc.id;
                                    return GestureDetector(
                                      onTap: () => setState(() {
                                        _selectedAccountId = acc.id;
                                        if (_selectedToAccountId == acc.id) {
                                          final other = accounts.where((a) => a.id != acc.id);
                                          _selectedToAccountId = other.isNotEmpty ? other.first.id : null;
                                        }
                                      }),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                        decoration: BoxDecoration(
                                          color: isSelected ? activeColor : Colors.white,
                                          borderRadius: BorderRadius.circular(16),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.02),
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.credit_card_rounded,
                                              color: isSelected ? Colors.white : const Color(0xFF4B5563),
                                              size: 16,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              acc.name,
                                              style: GoogleFonts.outfit(
                                                color: isSelected ? Colors.white : const Color(0xFF1F2937),
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                if (_selectedType == TransactionType.transfer) ...[
                                  const SizedBox(height: 20),
                                  Text(
                                    'To Account',
                                    style: GoogleFonts.outfit(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF6B7280),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (accounts.length < 2)
                                    Text(
                                      'Create at least 2 accounts to make a transfer.',
                                      style: GoogleFonts.outfit(color: Colors.red, fontSize: 13),
                                    )
                                  else
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 10,
                                      children: accounts.map((acc) {
                                        final isSameAsFrom = acc.id == _selectedAccountId;
                                        final isSelected = _selectedToAccountId == acc.id && !isSameAsFrom;
                                        return GestureDetector(
                                          onTap: isSameAsFrom
                                              ? null
                                              : () => setState(() => _selectedToAccountId = acc.id),
                                          child: Opacity(
                                            opacity: isSameAsFrom ? 0.4 : 1.0,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                              decoration: BoxDecoration(
                                                color: isSelected ? activeColor : Colors.white,
                                                borderRadius: BorderRadius.circular(16),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black.withValues(alpha: 0.02),
                                                    blurRadius: 6,
                                                  ),
                                                ],
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.swap_horiz_rounded,
                                                    color: isSelected ? Colors.white : const Color(0xFF4B5563),
                                                    size: 16,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    acc.name,
                                                    style: GoogleFonts.outfit(
                                                      color: isSelected ? Colors.white : const Color(0xFF1F2937),
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                ],
                              ],
                            );
                          },
                          loading: () => const CircularProgressIndicator(),
                          error: (err, _) => Text('Error loading accounts: $err', style: GoogleFonts.outfit(color: Colors.red)),
                        ),
                        const SizedBox(height: 24),

                        // 4. Date & Time Section
                        Text(
                          'Date',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: _selectDate,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.02),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.calendar_month_rounded, color: activeColor, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _formatDate(_selectedDate),
                                          style: GoogleFonts.outfit(
                                            color: const Color(0xFF1F2937),
                                            fontWeight: FontWeight.w500,
                                            fontSize: 13,
                                          ),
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
                                onTap: _selectTime,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.02),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.access_time_rounded, color: activeColor, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _formatTime(_selectedTime),
                                          style: GoogleFonts.outfit(
                                            color: const Color(0xFF1F2937),
                                            fontWeight: FontWeight.w500,
                                            fontSize: 13,
                                          ),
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

                        // 5. Category Section (Only for non-Transfer types)
                        if (_selectedType != TransactionType.transfer) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Category',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => EditCategoriesScreen(initialType: typeName),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade200,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.edit_rounded, size: 12, color: Color(0xFF4B5563)),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Edit',
                                        style: GoogleFonts.outfit(
                                          fontSize: 11,
                                          color: const Color(0xFF4B5563),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _buildCategoryGrid(filteredCategories),
                          const SizedBox(height: 24),
                        ],

                        // 6. Description (Optional)
                        Text(
                          'Description (Optional)',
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
                            controller: _noteController,
                            minLines: 3,
                            maxLines: 5,
                            style: GoogleFonts.outfit(fontSize: 14, color: const Color(0xFF1F2937)),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              hintText: 'Add a note...',
                              hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400, fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Fixed Button at bottom
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: BounceButton(
                onTap: _save,
                child: Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    color: activeColor,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.transactionToEdit != null ? 'Save Changes' : 'Add Transaction',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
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

  Widget _buildTypeTab(TransactionType type, String label, Color activeTabColor) {
    final isSelected = _selectedType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedType = type;
          if (type == TransactionType.transfer) {
            _selectedCategory = null;
          } else {
            final targetType = type == TransactionType.income ? 'INCOME' : 'EXPENSE';
            final matching = ref.read(categoriesProvider).where((c) => c.type == targetType);
            _selectedCategory = matching.isNotEmpty ? matching.first.name : null;
          }
        });
      },
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? activeTabColor : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: isSelected ? Colors.white : const Color(0xFF6B7280),
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryGrid(List<CategoryItem> categories) {
    // Show first 3 default categories, and 4th is "More"
    final List<Widget> items = [];

    for (int i = 0; i < 3 && i < categories.length; i++) {
      final cat = categories[i];
      final isSelected = _selectedCategory == cat.name;

      items.add(
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat.name),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? cat.foregroundColor : Colors.white,
                borderRadius: BorderRadius.circular(16),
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
                    cat.icon,
                    color: isSelected ? Colors.white : cat.foregroundColor,
                    size: 18,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat.name.split(' ')[0], // Show short name
                    style: GoogleFonts.outfit(
                      color: isSelected ? Colors.white : const Color(0xFF1F2937),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Add gaps
    if (items.length < 3) {
      for (int i = items.length; i < 3; i++) {
        items.add(const Expanded(child: SizedBox()));
      }
    }

    // More item
    final isMoreSelected = categories.isNotEmpty &&
        _selectedCategory != null &&
        !categories.take(3).any((c) => c.name == _selectedCategory);

    final selectedCatItem = categories.isEmpty
        ? null
        : categories.firstWhere(
            (c) => c.name == _selectedCategory,
            orElse: () => categories.first,
          );
    final moreBgColor = (isMoreSelected && selectedCatItem != null)
        ? selectedCatItem.foregroundColor
        : Colors.white;

    items.add(
      Expanded(
        child: GestureDetector(
          onTap: () => _showAllCategoriesSheet(categories),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: moreBgColor,
              borderRadius: BorderRadius.circular(16),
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
                  Icons.grid_view_rounded,
                  color: isMoreSelected ? Colors.white : const Color(0xFF4B5563),
                  size: 18,
                ),
                const SizedBox(height: 6),
                Text(
                  isMoreSelected ? _selectedCategory! : 'More',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: isMoreSelected ? Colors.white : const Color(0xFF1F2937),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Row(
      children: [
        items[0],
        const SizedBox(width: 8),
        items[1],
        const SizedBox(width: 8),
        items[2],
        const SizedBox(width: 8),
        items[3],
      ],
    );
  }

  void _save() {
    // Evaluate math expressions first
    final amountText = _amountController.text.trim();
    if (amountText.isNotEmpty) {
      final result = ExpressionEvaluator.evaluate(amountText);
      final doubleVal = result.toDouble();
      if (doubleVal == doubleVal.toInt().toDouble()) {
        _amountController.text = doubleVal.toInt().toString();
      } else {
        _amountController.text = doubleVal.toStringAsFixed(2);
      }
    }

    final toAmountText = _toAmountController.text.trim();
    if (toAmountText.isNotEmpty) {
      final result = ExpressionEvaluator.evaluate(toAmountText);
      final doubleVal = result.toDouble();
      if (doubleVal == doubleVal.toInt().toDouble()) {
        _toAmountController.text = doubleVal.toInt().toString();
      } else {
        _toAmountController.text = doubleVal.toStringAsFixed(2);
      }
    }

    if (_formKey.currentState!.validate()) {
      if (_selectedAccountId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please create or select an account first.', style: GoogleFonts.outfit()),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
        return;
      }

      if (_selectedType == TransactionType.transfer &&
          (_selectedToAccountId == null || _selectedToAccountId == _selectedAccountId)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please select a different destination account.', style: GoogleFonts.outfit()),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
        return;
      }

      final accounts = ref.read(accountsProvider).value ?? <Account>[];
      Account? fromAcc;
      Account? toAcc;
      for (final acc in accounts) {
        if (acc.id == _selectedAccountId) fromAcc = acc;
        if (acc.id == _selectedToAccountId) toAcc = acc;
      }
      final fromCurrency = fromAcc?.currency ?? 'MYR';
      final isCrossCurrencyTransfer = _selectedType == TransactionType.transfer &&
          fromAcc != null &&
          toAcc != null &&
          fromAcc.currency.toUpperCase() != toAcc.currency.toUpperCase();

      final transactionDate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      final isEditing = widget.transactionToEdit != null;

      final tx = Transaction(
        id: isEditing ? widget.transactionToEdit!.id : UuidGenerator.generate(),
        accountId: _selectedAccountId!,
        toAccountId: _selectedType == TransactionType.transfer ? _selectedToAccountId : null,
        type: _selectedType,
        category: _selectedType == TransactionType.transfer
            ? 'Transfer'
            : (_selectedCategory ?? 'Other'),
        amount: Decimal.parse(_amountController.text.trim()),
        toAmount: isCrossCurrencyTransfer ? Decimal.parse(_toAmountController.text.trim()) : null,
        currency: fromCurrency,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        createdAt: transactionDate,
      );

      if (isEditing) {
        ref.read(transactionsProvider.notifier).updateTransaction(tx);
      } else {
        ref.read(transactionsProvider.notifier).addTransaction(tx);
      }
      HapticFeedback.lightImpact();
      _isSaving = true;
      Navigator.pop(context);
    }
  }
}
