import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/expression_evaluator.dart';

class CalculatorKeyboardState {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool isVisible;

  CalculatorKeyboardState({
    this.controller,
    this.focusNode,
    this.isVisible = false,
  });

  CalculatorKeyboardState copyWith({
    TextEditingController? controller,
    FocusNode? focusNode,
    bool? isVisible,
  }) {
    return CalculatorKeyboardState(
      controller: controller ?? this.controller,
      focusNode: focusNode ?? this.focusNode,
      isVisible: isVisible ?? this.isVisible,
    );
  }
}

class CalculatorKeyboardNotifier extends Notifier<CalculatorKeyboardState> {
  @override
  CalculatorKeyboardState build() => CalculatorKeyboardState();

  void register(TextEditingController controller, FocusNode focusNode) {
    // If we're already registered, just make sure we are visible
    state = CalculatorKeyboardState(
      controller: controller,
      focusNode: focusNode,
      isVisible: true,
    );
  }

  void unregister() {
    state = CalculatorKeyboardState(isVisible: false);
  }

  void unregisterIfController(TextEditingController controller) {
    if (state.controller == controller) {
      state = CalculatorKeyboardState(isVisible: false);
    }
  }

  void append(String char) {
    final ctrl = state.controller;
    if (ctrl == null) return;

    final text = ctrl.text;
    final selection = ctrl.selection;

    int start = selection.start;
    int end = selection.end;

    if (start < 0 || end < 0) {
      start = text.length;
      end = text.length;
    }

    final newText = text.replaceRange(start, end, char);
    ctrl.text = newText;
    ctrl.selection = TextSelection.collapsed(offset: start + char.length);
  }

  void backspace() {
    final ctrl = state.controller;
    if (ctrl == null) return;

    final text = ctrl.text;
    final selection = ctrl.selection;

    int start = selection.start;
    int end = selection.end;

    if (start < 0 || end < 0) return;

    if (start == end) {
      if (start > 0) {
        final newText = text.replaceRange(start - 1, start, '');
        ctrl.text = newText;
        ctrl.selection = TextSelection.collapsed(offset: start - 1);
      }
    } else {
      final newText = text.replaceRange(start, end, '');
      ctrl.text = newText;
      ctrl.selection = TextSelection.collapsed(offset: start);
    }
  }

  void clear() {
    final ctrl = state.controller;
    if (ctrl == null) return;
    ctrl.clear();
    ctrl.selection = const TextSelection.collapsed(offset: 0);
  }

  void evaluate() {
    final ctrl = state.controller;
    if (ctrl == null || ctrl.text.trim().isEmpty) return;

    final result = ExpressionEvaluator.evaluate(ctrl.text);
    // Format to a clean decimal display (e.g. removing trailing fractional .0 if whole)
    final doubleVal = result.toDouble();
    String resultStr;
    if (doubleVal == doubleVal.toInt().toDouble()) {
      resultStr = doubleVal.toInt().toString();
    } else {
      resultStr = doubleVal.toStringAsFixed(2);
    }

    ctrl.text = resultStr;
    ctrl.selection = TextSelection.collapsed(offset: ctrl.text.length);
  }
}

final calculatorKeyboardProvider = NotifierProvider<CalculatorKeyboardNotifier, CalculatorKeyboardState>(
  CalculatorKeyboardNotifier.new,
);
