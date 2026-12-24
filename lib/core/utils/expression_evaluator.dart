import 'package:decimal/decimal.dart';

class ExpressionEvaluator {
  /// Evaluates an arithmetic expression and returns a Decimal.
  /// If the expression is invalid, returns Decimal.zero.
  static Decimal evaluate(String input) {
    // Sanitize input (remove spaces)
    final sanitized = input.replaceAll(' ', '');
    if (sanitized.isEmpty) return Decimal.zero;

    try {
      final parser = _ExpressionParser(sanitized);
      final resVal = parser.parse();
      // Format to maximum 4 decimal places to prevent floating point issues and convert to Decimal
      final resStr = resVal.toStringAsFixed(4);
      // Parse as Decimal
      return Decimal.tryParse(resStr) ?? Decimal.zero;
    } catch (_) {
      return Decimal.zero;
    }
  }
}

class _ExpressionParser {
  final String text;
  int index = 0;

  _ExpressionParser(this.text);

  double parse() {
    return _parseExpression();
  }

  double _parseExpression() {
    double result = _parseTerm();
    while (index < text.length) {
      final op = text[index];
      if (op == '+' || op == '-') {
        index++;
        final nextTerm = _parseTerm();
        if (op == '+') {
          result += nextTerm;
        } else {
          result -= nextTerm;
        }
      } else {
        break;
      }
    }
    return result;
  }

  double _parseTerm() {
    double result = _parseFactor();
    while (index < text.length) {
      final op = text[index];
      if (op == '*' || op == '/') {
        index++;
        final nextFactor = _parseFactor();
        if (op == '*') {
          result *= nextFactor;
        } else {
          if (nextFactor == 0.0) {
            result = 0.0; // avoid division by zero crash
          } else {
            result /= nextFactor;
          }
        }
      } else {
        break;
      }
    }
    return result;
  }

  double _parseFactor() {
    if (index >= text.length) return 0.0;

    // Handle signs
    bool isNegative = false;
    if (text[index] == '-') {
      isNegative = true;
      index++;
    } else if (text[index] == '+') {
      index++;
    }

    if (index >= text.length) return 0.0;

    if (text[index] == '(') {
      index++; // consume '('
      final val = _parseExpression();
      if (index < text.length && text[index] == ')') {
        index++; // consume ')'
      }
      return isNegative ? -val : val;
    }

    final start = index;
    while (index < text.length &&
        (RegExp(r'[0-9.]').hasMatch(text[index]))) {
      index++;
    }

    final numStr = text.substring(start, index);
    final val = double.tryParse(numStr) ?? 0.0;
    return isNegative ? -val : val;
  }
}
