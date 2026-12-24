# Task List: Account & Asset Management

## 1. Data Models & Database
- [x] Define `Account` and `FixedDeposit` Dart models.
- [x] Create `accounts` and `fixed_deposits` tables in local `sqflite`.
- [x] Implement `AccountRepository` with local/remote sync logic.

## 2. Business Logic (Riverpod)
- [x] Implement `AccountProvider` for managing account list state.
- [x] Implement `AssetOverviewProvider` to aggregate balances (converted to MYR).
- [x] Logic for adding/editing/deleting Bank and E-Wallet accounts.

## 3. UI Implementation
- [x] Build "Account Overview" dashboard.
- [x] Build "Add/Edit Account" form.
- [x] Build "Fixed Deposit" details page with expiry tracking.

## 4. FD Maturity Alerts
- [ ] Write Supabase Edge Function to check for FD maturity.
- [ ] Setup `pg_cron` schedule for daily checks.
- [ ] Integrate `firebase_messaging` for local push notifications on maturity.
