# Task List: Social Debt Tracker

## 1. Data Models & Database
- [ ] Define `BillSplit` and `Debtor` Dart models.
- [ ] Create local tables for `bill_splits` and `debtors`.
- [ ] Implement `DebtRepository`.

## 2. Bill Splitting Logic
- [ ] Build "Create Split Bill" wizard (Enter amount -> Select friends -> Define shares).
- [ ] Logic for calculating uneven splits (Decimal precision).

## 3. Settlement Workflow
- [ ] Write Supabase RPC `settle_debt(debtor_id)`.
    - Returns updated balance and new transaction.
- [ ] Implement `SettlementService` in Flutter.
- [ ] Add "Online Status" check to disable "Mark as Paid" when offline.

## 4. UI Implementation
- [ ] Build "Debt Dashboard" (Who owes me / Who I owe).
- [ ] Build "Debtor Detail" view with settlement history.
- [ ] Implement "Mark as Paid" interaction with optimistic UI update (via RPC return).
