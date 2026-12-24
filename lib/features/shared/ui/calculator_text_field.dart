import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/calculator_keyboard_provider.dart';

class CalculatorTextField extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final TextStyle? style;
  final InputDecoration? decoration;
  final FormFieldValidator<String>? validator;
  final TextAlign textAlign;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  const CalculatorTextField({
    super.key,
    required this.controller,
    this.focusNode,
    this.style,
    this.decoration,
    this.validator,
    this.textAlign = TextAlign.start,
    this.autofocus = false,
    this.onChanged,
  });

  @override
  ConsumerState<CalculatorTextField> createState() => _CalculatorTextFieldState();
}

class _CalculatorTextFieldState extends ConsumerState<CalculatorTextField> {
  late FocusNode _focusNode;
  late CalculatorKeyboardNotifier _keyboardNotifier;

  @override
  void initState() {
    super.initState();
    _keyboardNotifier = ref.read(calculatorKeyboardProvider.notifier);
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChange);

    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusNode.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    // Defer provider mutation so disposing while focused doesn't throw during widget tree teardown
    final controller = widget.controller;
    Future.microtask(() {
      try {
        _keyboardNotifier.unregisterIfController(controller);
      } catch (_) {
        // Provider container may already be disposed
      }
    });
    // Only dispose if it was created internally
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _onFocusChange() {
    if (!mounted || !context.mounted) return;

    if (_focusNode.hasFocus) {
      ref.read(calculatorKeyboardProvider.notifier).register(widget.controller, _focusNode);
    } else {
      final activeState = ref.read(calculatorKeyboardProvider);
      if (activeState.controller == widget.controller) {
        ref.read(calculatorKeyboardProvider.notifier).unregister();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      focusNode: _focusNode,
      style: widget.style,
      decoration: widget.decoration,
      validator: widget.validator,
      textAlign: widget.textAlign,
      onChanged: widget.onChanged,
      readOnly: true,
      showCursor: false,
      keyboardType: TextInputType.none,
      enableInteractiveSelection: true,
    );
  }
}
