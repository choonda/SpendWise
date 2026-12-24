# Task List: Multi-Currency & Automation

## 1. Currency Service
- [x] Integrate Frankfurter API client.
- [x] Create `ExchangeRate` table in `sqflite` and Supabase.
- [x] Implement daily rate refresh logic with 24h cache check.
- [ ] Add "Using offline rates" warning UI.

## 2. Weekly Asset Snapshots
- [x] Define `AssetSnapshot` Dart model.
- [ ] Implement `SnapshotManager` weekly timer logic (Every Sunday).
- [ ] Setup local push notification reminder for Sunday entry.
- [ ] Build "Snapshot Entry" UI for manual asset value input.
- [ ] Build "Backfill Banner" UI for missed entries.

## 3. Data Visualization
- [ ] Integrate `fl_chart`.
- [ ] Build "Net Worth Growth Chart" (MYR vs Time).
- [ ] Build "Asset Distribution" Pie Chart.
