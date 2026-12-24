import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/core/models/account.dart';
import 'package:money_tracker/core/models/transaction.dart';
import 'package:money_tracker/core/providers/exchange_rates_provider.dart';
import 'package:money_tracker/core/providers/profile_provider.dart';
import 'package:money_tracker/core/providers/security_provider.dart';
import 'package:money_tracker/core/providers/shared_preferences_provider.dart';
import 'package:money_tracker/features/accounts/providers/accounts_provider.dart';
import 'package:money_tracker/features/accounts/providers/asset_overview_provider.dart';
import 'package:money_tracker/features/accounts/ui/account_overview_screen.dart';
import 'package:money_tracker/features/accounts/ui/add_edit_account_screen.dart';
import 'package:money_tracker/features/analytics/providers/spending_provider.dart';
import 'package:money_tracker/features/analytics/ui/analytics_screen.dart';
import 'package:money_tracker/features/ledger/providers/categories_provider.dart';
import 'package:money_tracker/features/ledger/providers/transactions_provider.dart';
import 'package:money_tracker/features/ledger/ui/quick_log_screen.dart';
import 'package:money_tracker/features/ledger/ui/transaction_details_screen.dart';
import 'package:money_tracker/features/shared/ui/biometric_lock_gate.dart';
import 'package:money_tracker/features/shared/ui/calculator_text_field.dart';
import 'package:money_tracker/features/shared/ui/dashboard_screen.dart';
import 'package:money_tracker/features/shared/ui/home_screen.dart';
import 'package:money_tracker/features/social/providers/debt_provider.dart';
import 'package:money_tracker/core/models/social_debt.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTransactionsNotifier extends TransactionsNotifier {
  final List<Transaction> _items;
  _FakeTransactionsNotifier(this._items);

  @override
  Future<List<Transaction>> build() async => _items;
}

class _FakeAccountsNotifier extends AccountsNotifier {
  final List<Account> _items;
  _FakeAccountsNotifier(this._items);

  @override
  Future<List<Account>> build() async => _items;
}

class _FixedMonthNotifier extends SelectedMonthNotifier {
  final int _month;
  _FixedMonthNotifier(this._month);

  @override
  int build() => _month;
}

class _FakeExchangeRatesNotifier extends ExchangeRatesNotifier {
  final ExchangeRatesState _state;
  _FakeExchangeRatesNotifier(this._state);

  @override
  Future<ExchangeRatesState> build() async => _state;
}

class _FakeBillSplitsNotifier extends BillSplitsNotifier {
  @override
  Future<List<BillSplit>> build() async => const [];
}

class _FakeAllDebtorsNotifier extends AllDebtorsNotifier {
  @override
  Future<List<Debtor>> build() async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Balance visibility persists across container restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final container1 = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    expect(container1.read(balanceVisibilityProvider), isTrue);

    await container1.read(balanceVisibilityProvider.notifier).toggle();
    expect(container1.read(balanceVisibilityProvider), isFalse);
    container1.dispose();

    final reloadedPrefs = await SharedPreferences.getInstance();
    final container2 = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(reloadedPrefs)],
    );
    expect(container2.read(balanceVisibilityProvider), isFalse);
    container2.dispose();
  });

  test('UsernameNotifier reads saved username synchronously without flash', () async {
    SharedPreferences.setMockInitialValues({'profile_username': 'Alex'});
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    expect(container.read(usernameProvider), 'Alex');
    container.dispose();
  });

  test('Transaction serializes and deserializes toAccountId for transfers', () {
    final tx = Transaction(
      id: 'tx_transfer_1',
      accountId: 'acc_from',
      toAccountId: 'acc_to',
      type: TransactionType.transfer,
      category: 'Transfer',
      amount: Decimal.fromInt(250),
      note: 'Move to savings',
      createdAt: DateTime(2026, 12, 24, 10, 30),
    );
    final restored = Transaction.fromJson(tx.toJson());
    expect(restored.accountId, 'acc_from');
    expect(restored.toAccountId, 'acc_to');
    expect(restored.type, TransactionType.transfer);
    expect(restored.amount, Decimal.fromInt(250));
    expect(restored.note, 'Move to savings');
  });

  test('Custom categories persist and deletions persist across restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final container1 = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    final initialCount = container1.read(categoriesProvider).length;

    await container1.read(categoriesProvider.notifier).addCategory(
          'Coffee',
          Icons.pets_rounded,
          const Color(0xFFE0F2FE),
          const Color(0xFF0284C7),
          'EXPENSE',
        );
    expect(container1.read(categoriesProvider).length, initialCount + 1);
    final added = container1.read(categoriesProvider).last;
    expect(added.name, 'Coffee');
    expect(added.icon.codePoint, Icons.pets_rounded.codePoint);
    container1.dispose();

    final reloadedPrefs = await SharedPreferences.getInstance();
    final container2 = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(reloadedPrefs)],
    );
    final persisted = container2.read(categoriesProvider);
    expect(persisted.any((c) => c.name == 'Coffee'), isTrue);
    final persistedCoffee = persisted.firstWhere((c) => c.name == 'Coffee');
    expect(persistedCoffee.icon.codePoint, Icons.pets_rounded.codePoint);

    await container2.read(categoriesProvider.notifier).removeCategory(persistedCoffee.id);
    expect(container2.read(categoriesProvider).any((c) => c.name == 'Coffee'), isFalse);
    container2.dispose();

    final container3 = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      ],
    );
    expect(container3.read(categoriesProvider).any((c) => c.name == 'Coffee'), isFalse);
    container3.dispose();
  });

  testWidgets('Recent transactions shows all entries from latest 3 active days and omits Cash fallback',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final day0 = DateTime(now.year, now.month, now.day, 12, 0);
    final day1 = day0.subtract(const Duration(days: 1));
    final day3 = day0.subtract(const Duration(days: 3)); // skipped day 2
    final day5 = day0.subtract(const Duration(days: 5)); // 4th active day

    Transaction makeTx(String id, DateTime dt, String? note) => Transaction(
          id: id,
          accountId: 'acc_1',
          type: TransactionType.expense,
          category: 'Food & Dining',
          amount: Decimal.fromInt(10),
          note: note,
          createdAt: dt,
        );

    final txs = [
      makeTx('d0_0', day0, null), // empty note should NOT render 'Cash'
      for (var i = 1; i < 4; i++) makeTx('d0_$i', day0.add(Duration(minutes: i)), 'Day0-$i'),
      for (var i = 0; i < 3; i++) makeTx('d1_$i', day1.add(Duration(minutes: i)), 'Day1-$i'),
      for (var i = 0; i < 2; i++) makeTx('d3_$i', day3.add(Duration(minutes: i)), 'Day3-$i'),
      makeTx('d5_0', day5, 'Day5-0'),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          assetOverviewProvider.overrideWith((ref) async => Decimal.fromInt(1000)),
          transactionsProvider.overrideWith(() => _FakeTransactionsNotifier(txs)),
        ],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cash'), findsNothing);
    for (var i = 1; i < 4; i++) {
      expect(find.text('Day0-$i'), findsOneWidget);
    }
    for (var i = 0; i < 3; i++) {
      expect(find.text('Day1-$i'), findsOneWidget);
    }
    for (var i = 0; i < 2; i++) {
      expect(find.text('Day3-$i'), findsOneWidget);
    }
    expect(find.text('Day5-0'), findsNothing);
  });

  testWidgets('Analytics screen renders without overflow at 390px and scrolls Dec into view',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          transactionsProvider.overrideWith(() => _FakeTransactionsNotifier(const [])),
          selectedMonthProvider.overrideWith(() => _FixedMonthNotifier(12)),
        ],
        child: const MaterialApp(home: AnalyticsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final decRect = tester.getRect(find.text('Dec'));
    expect(decRect.left, greaterThanOrEqualTo(0));
    expect(decRect.right, lessThanOrEqualTo(390));
  });

  testWidgets('TransactionDetailsScreen shows From/To Account and Note for transfers',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final accounts = [
      Account(id: 'a1', name: 'Maybank', type: AccountType.bank, balance: Decimal.fromInt(500)),
      Account(id: 'a2', name: 'TNG eWallet', type: AccountType.eWallet, balance: Decimal.fromInt(100)),
    ];
    final transferTx = Transaction(
      id: 't1',
      accountId: 'a1',
      toAccountId: 'a2',
      type: TransactionType.transfer,
      category: 'Transfer',
      amount: Decimal.fromInt(50),
      note: 'Top up wallet',
      createdAt: DateTime(2026, 12, 24, 15, 0),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          accountsProvider.overrideWith(() => _FakeAccountsNotifier(accounts)),
        ],
        child: MaterialApp(home: TransactionDetailsScreen(transaction: transferTx)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('From Account'), findsOneWidget);
    expect(find.text('Maybank'), findsOneWidget);
    expect(find.text('To Account'), findsOneWidget);
    expect(find.text('TNG eWallet'), findsOneWidget);
    expect(find.text('Note'), findsOneWidget);
    expect(find.text('Top up wallet'), findsOneWidget);
  });

  testWidgets('CalculatorTextField disposes safely while focused', (WidgetTester tester) async {
    final controller = TextEditingController(text: '10');
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: CalculatorTextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Unmount while focused — should not throw a Riverpod provider-in-dispose exception
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: Scaffold())));
    await tester.pumpAndSettle();
  });

  test('ExchangeRatesState converts between MYR, USD, and SGD accurately', () {
    final rates = ExchangeRatesState(
      ratesToMYR: {
        'MYR': Decimal.one,
        'USD': Decimal.parse('4.40'),
        'SGD': Decimal.parse('3.25'),
      },
    );

    expect(rates.toMYR(Decimal.fromInt(100), 'USD'), Decimal.parse('440.00'));
    expect(rates.convert(Decimal.parse('440'), 'MYR', 'USD'), Decimal.parse('100'));
    expect(rates.convert(Decimal.parse('100'), 'USD', 'MYR'), Decimal.parse('440.00'));
    expect(rates.convert(Decimal.parse('100'), 'SGD', 'MYR'), Decimal.parse('325.00'));
  });

  testWidgets('AccountOverviewScreen displays native USD, ≈ RM subtitle, and converted group total',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final fakeRates = ExchangeRatesState(
      ratesToMYR: {
        'MYR': Decimal.one,
        'USD': Decimal.parse('4.40'),
        'SGD': Decimal.parse('3.25'),
      },
    );
    final accounts = [
      Account(
        id: 'acc_myr',
        name: 'Maybank',
        type: AccountType.bank,
        balance: Decimal.fromInt(100),
        currency: 'MYR',
      ),
      Account(
        id: 'acc_usd',
        name: 'Wise USD',
        type: AccountType.bank,
        balance: Decimal.fromInt(100),
        currency: 'USD',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          exchangeRatesProvider.overrideWith(() => _FakeExchangeRatesNotifier(fakeRates)),
          accountsProvider.overrideWith(() => _FakeAccountsNotifier(accounts)),
          transactionsProvider.overrideWith(() => _FakeTransactionsNotifier(const [])),
        ],
        child: const MaterialApp(home: AccountOverviewScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('USD 100.00'), findsOneWidget);
    expect(find.text('≈ RM 440.00'), findsOneWidget);
    // Total Balance card AND Bank group header both show converted RM 540.00
    expect(find.text('RM 540.00'), findsNWidgets(2));

    // Toggle hide balance — Total Balance, group header, and individual account balances should all hide
    await tester.tap(find.byIcon(Icons.visibility));
    await tester.pumpAndSettle();

    expect(find.text('USD 100.00'), findsNothing);
    expect(find.text('≈ RM 440.00'), findsNothing);
    expect(find.text('RM 540.00'), findsNothing);
    expect(find.text('RM 100.00'), findsNothing);
    expect(find.text('USD ••••••'), findsOneWidget);
    // Total Balance + Bank group header + Maybank row = 3 'RM ••••••'
    expect(find.text('RM ••••••'), findsNWidgets(3));
  });

  testWidgets('TransactionDetailsScreen shows Sent and Received amounts for cross-currency transfer',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final accounts = [
      Account(id: 'a1', name: 'Maybank', type: AccountType.bank, balance: Decimal.fromInt(500), currency: 'MYR'),
      Account(id: 'a2', name: 'Wise USD', type: AccountType.bank, balance: Decimal.fromInt(100), currency: 'USD'),
    ];
    final transferTx = Transaction(
      id: 't_fx',
      accountId: 'a1',
      toAccountId: 'a2',
      type: TransactionType.transfer,
      category: 'Transfer',
      amount: Decimal.parse('445.00'),
      toAmount: Decimal.parse('100.00'),
      currency: 'MYR',
      note: 'Wise transfer with fee',
      createdAt: DateTime(2026, 12, 24, 16, 0),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          accountsProvider.overrideWith(() => _FakeAccountsNotifier(accounts)),
        ],
        child: MaterialApp(home: TransactionDetailsScreen(transaction: transferTx)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sent Amount'), findsOneWidget);
    expect(find.text('RM 445.00'), findsOneWidget);
    expect(find.text('Received Amount'), findsOneWidget);
    expect(find.text('USD 100.00'), findsOneWidget);
  });

  testWidgets('HomeScreen supports horizontal tab swipe and bottom swipe-up to open QuickLog',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          exchangeRatesProvider.overrideWith(() => _FakeExchangeRatesNotifier(ExchangeRatesState.fallback)),
          accountsProvider.overrideWith(() => _FakeAccountsNotifier(const [])),
          transactionsProvider.overrideWith(() => _FakeTransactionsNotifier(const [])),
          billSplitsProvider.overrideWith(_FakeBillSplitsNotifier.new),
          allDebtorsProvider.overrideWith(_FakeAllDebtorsNotifier.new),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Starts on Dashboard (tab 0)
    expect(find.text('Recent Transactions'), findsOneWidget);

    // Swipe right-to-left to Accounts (tab 1)
    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Accounts'), findsOneWidget);

    // Swipe left-to-right back to Dashboard (tab 0)
    await tester.drag(find.byType(PageView), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Recent Transactions'), findsOneWidget);

    // Swipe upward on bottom nav bar to open QuickLogScreen
    await tester.fling(find.byKey(const Key('bottom_nav_swipe_zone')), const Offset(0, -120), 600);
    await tester.pumpAndSettle();
    expect(find.byType(QuickLogScreen), findsOneWidget);
  });

  testWidgets('QuickLogScreen prompts discard dialog only when user has unsaved edits',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final accounts = [
      Account(id: 'a1', name: 'Maybank', type: AccountType.bank, balance: Decimal.fromInt(500)),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          accountsProvider.overrideWith(() => _FakeAccountsNotifier(accounts)),
          transactionsProvider.overrideWith(() => _FakeTransactionsNotifier(const [])),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const QuickLogScreen()),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    // 1. Open and close with NO edits -> closes immediately with no dialog
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(QuickLogScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.byType(QuickLogScreen), findsNothing);

    // 2. Open, type a note, and tap Close -> shows Discard dialog
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Add a note...'), 'Lunch');
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);

    // Tap Continue Editing -> stays on QuickLogScreen
    await tester.tap(find.text('Continue Editing'));
    await tester.pumpAndSettle();
    expect(find.byType(QuickLogScreen), findsOneWidget);

    // Tap Close again and Discard -> exits QuickLogScreen
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(QuickLogScreen), findsNothing);
  });

  testWidgets('AddEditAccountScreen prompts discard dialog when name is edited',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          exchangeRatesProvider.overrideWith(() => _FakeExchangeRatesNotifier(ExchangeRatesState.fallback)),
          accountsProvider.overrideWith(() => _FakeAccountsNotifier(const [])),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddEditAccountScreen()),
                  );
                },
                child: const Text('Open Account'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'e.g., Main Wallet'), 'CIMB');
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(AddEditAccountScreen), findsNothing);
  });

  test('BiometricLockNotifier persists enabled state across restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final container1 = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    expect(container1.read(biometricLockProvider), isFalse);

    await container1.read(biometricLockProvider.notifier).setEnabled(true);
    expect(container1.read(biometricLockProvider), isTrue);
    container1.dispose();

    final container2 = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      ],
    );
    expect(container2.read(biometricLockProvider), isTrue);
    container2.dispose();
  });

  testWidgets('BiometricLockGate shows child when disabled and lock screen when enabled',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'biometric_lock_enabled': false});
    final prefsDisabled = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefsDisabled)],
        child: const MaterialApp(
          home: BiometricLockGate(child: Text('Unlocked Content')),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Unlocked Content'), findsOneWidget);
    expect(find.text('SpendWise Locked'), findsNothing);

    SharedPreferences.setMockInitialValues({'biometric_lock_enabled': true});
    final prefsEnabled = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('locked_scope'),
        overrides: [sharedPreferencesProvider.overrideWithValue(prefsEnabled)],
        child: const MaterialApp(
          home: BiometricLockGate(
            key: ValueKey('locked_gate'),
            child: Text('Unlocked Content'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('SpendWise Locked'), findsOneWidget);
    expect(find.text('Unlock'), findsOneWidget);
    expect(find.text('Unlocked Content'), findsNothing);
  });
}
