# Task List: Core Ledger & Search

## 1. Data Models & Database
- [x] Define `Transaction` Dart model.
- [x] Create `transactions` table in local `sqflite` with sync status flag.
- [x] Implement `TransactionRepository` with offline queuing support.

## 2. Business Logic (Riverpod)
- [x] Implement `TransactionProvider` for CRUD operations.
- [x] Implement `CalendarProvider` to map transactions to daily summaries.
- [x] Implement `SearchService` with debouncing and multi-category filtering.

## 3. UI Implementation
- [x] Build "Quick Log" transaction entry screen.
- [x] Build "Smart Calendar View" with month selection.
- [x] Build "Transaction History" list with advanced filter modal.
- [x] Build "Daily Detail" view (drill-down from calendar).

## 4. Offline Sync
- [ ] Implement background sync logic to push queued transactions when online.
