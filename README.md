# SpendWise

A local-first personal finance, multi-currency wallet, analytics, and split-bill tracker built with **Flutter** and **Riverpod**.

## Features

### Dashboard & Quick Ledger
- **Total Balance Overview:** Displays your combined balance converted to **MYR (`RM`)**, with a Month / Year Income & Expenses summary and persistent balance-hiding (`RM ••••••`) across app restarts.
- **Recent Transactions:** Groups and displays all transactions from the **latest 3 active days** with daily expense totals.
- **Fast Logging & Calculator Keyboard:** Built-in arithmetic calculator keyboard (`+`, `-`, `*`, `/`) for entering transaction amounts, account balances, and split bills, with tap-outside keyboard dismissal and unsaved-changes confirmation prompts.
- **Persistent Custom Categories:** Add or delete Expense and Income categories with custom icons and color schemes—persisted across restarts.
- **Undo Delete:** 4-second `UNDO` SnackBar after deleting a transaction to prevent accidental data loss.

### Accounts & Multi-Currency (`MYR`, `USD`, `SGD`)
- **Multi-Currency Accounts:** Supports Cash, Bank, Credit Card, E-Wallet, Savings, and Investment accounts in `MYR`, `USD`, and `SGD`.
- **Live Exchange Rates:** Fetches live `USD → MYR` and `SGD → MYR` rates via the free [Frankfurter API](https://www.frankfurter.app/) with 24-hour local caching, offline fallback, pull-to-refresh, and a one-tap currency refresh button.
- **Auto-Convert on Currency Change:** Switching an existing account's currency automatically converts its balance using the current exchange rate.
- **From → To & Cross-Currency Transfers:** Transfer money between any two accounts without distorting Total Balance. Cross-currency transfers let you enter both **Transfer Amount** and **Receive Amount** manually to account for real bank/platform rates and fees.
- **Privacy Sync:** Hiding Total Balance also hides all group totals, individual account balances, and `≈ RM` equivalents on the Accounts screen.

### Analytics & Calendar
- **Interactive Calendar:** Monthly calendar highlighting transaction days with daily net totals (converted to `RM`) and an Activity Details bottom sheet.
- **Expense & Income Breakdown:** Interactive donut chart and category progress bars with drill-down category transaction sheets and a Weekly Spending view.
- **Auto-Scrolling Month Bar:** Automatically scrolls to the current month on open and stays synced when swiping calendar months.

### Social Debt & Split Bills
- **Equal & Custom Splits:** Split bills equally (with an **"Include myself in split"** toggle and live per-friend preview) or assign custom amounts per friend with live total calculation.
- **Settlement & Reminders:** Track pending vs. paid debtors and send one-tap WhatsApp or Telegram payment reminders with the split event description.

### Navigation, Security & Export
- **Gesture Navigation:** Swipe horizontally between **Dashboard ↔ Accounts ↔ Analytics ↔ Social Debt** (with preserved scroll state), or swipe up from the floating bottom bar to open **Add Transaction**.
- **Biometric / Device Lock:** Optional fingerprint, Face ID, or device PIN lock (configurable under **Settings → Security**) that locks on cold start and after 60 seconds in the background.
- **CSV Export:** Export all transactions to CSV via the native Share sheet on Android/iOS or direct browser download on Web.

---

## Tech Stack

- **Framework:** Flutter (Dart SDK `^3.11.1`)
- **State Management:** Riverpod 3 (`flutter_riverpod`)
- **Local Storage:** SQLite (`sqflite`) for accounts, transactions, exchange rates, and split bills; `shared_preferences` for user settings, categories, balance visibility, and lock preferences
- **Precision Math:** `decimal` for financial calculations
- **UI & Charts:** `fl_chart`, `table_calendar`, `google_fonts`
- **Platform & Security:** `local_auth`, `share_plus`, `path_provider`, `url_launcher`, `quick_actions`

---

## Project Structure

```text
lib/
├── main.dart                     # App entry point, SharedPreferences preload, BiometricLockGate
├── core/
│   ├── models/                   # Account, Transaction, ExchangeRate, SocialDebt, etc.
│   ├── persistence/              # SQLite DatabaseHelper (schema & migrations v1–v5)
│   ├── providers/                # SharedPreferences, ExchangeRates, Profile, Security
│   ├── repositories/             # SQLite + Web fallback repositories
│   ├── services/                 # Frankfurter CurrencyService
│   └── utils/                    # CurrencyConverter, ExpressionEvaluator, UuidGenerator
└── features/
    ├── accounts/                 # Accounts overview, details, add/edit account
    ├── analytics/                # Calendar, breakdown chart, category sheet, weekly spending
    ├── ledger/                   # QuickLog, transaction details, categories editor
    ├── shared/                   # HomeScreen (PageView + nav), Dashboard, Settings, CalculatorKeyboard, BiometricLockGate
    └── social/                   # Split bill creation, details, debtors dashboard & reminders
```

---

## Getting Started

### Prerequisites
- Flutter SDK installed (`flutter doctor` passing)
- Android Studio / Xcode (for mobile builds) or Chrome (for web testing)

### Install Dependencies
```bash
flutter pub get
```

### Run the App
```bash
# On a connected Android/iOS device or emulator
flutter run

# On Chrome (use a fixed port so localStorage persists across restarts)
flutter run -d chrome --web-port=55555
```

### Run Analysis & Tests
```bash
flutter analyze
flutter test
```

### Build Release APK (Android)
```bash
# Universal release APK
flutter build apk --release

# Smaller per-ABI APKs (e.g. arm64-v8a)
flutter build apk --split-per-abi
```
