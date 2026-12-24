import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:quick_actions/quick_actions.dart';
import '../../ledger/ui/quick_log_screen.dart';
import '../../social/ui/debt_dashboard_screen.dart';

class QuickActionService {
  static final QuickActionService _instance = QuickActionService._internal();
  factory QuickActionService() => _instance;
  QuickActionService._internal();

  final QuickActions _quickActions = const QuickActions();

  void initialize(BuildContext context) {
    if (kIsWeb) return;

    _quickActions.initialize((shortcutType) {
      if (shortcutType == 'action_log_expense') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const QuickLogScreen()),
        );
      } else if (shortcutType == 'action_view_debt') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const DebtDashboardScreen()),
        );
      }
    });

    _quickActions.setShortcutItems(<ShortcutItem>[
      const ShortcutItem(
        type: 'action_log_expense',
        localizedTitle: 'Log Expense',
        icon: 'icon_expense',
      ),
      const ShortcutItem(
        type: 'action_view_debt',
        localizedTitle: 'View Debt',
        icon: 'icon_debt',
      ),
    ]);
  }
}
