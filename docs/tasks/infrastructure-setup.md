# Task List: Infrastructure & Setup

## 1. Project Initialization
- [x] Initialize Flutter project (Android & iOS).
- [x] Configure `pubspec.yaml` with required dependencies:
    - `supabase_flutter`, `riverpod`, `flutter_riverpod`, `decimal`, `sqflite`, `path`, `home_widget`, `quick_actions`, `fl_chart`, `firebase_messaging`.
- [x] Setup folder structure (lib/core, lib/features, lib/shared).

## 2. Supabase Integration
- [x] Create Supabase project and obtain URL/Anon Key.
- [x] Initialize Supabase in `main.dart`.
- [x] Implement Supabase Auth Service.
- [ ] Configure Social Login (Google/Apple) in Supabase dashboard and app. (Native setup required)

## 3. Local Persistence & ID Strategy
- [x] Setup `sqflite` database helper.
- [x] Implement Client-Side UUID v4 generator utility.
- [x] Define base repository interface for offline-to-online sync.

## 4. Financial Configuration
- [x] Setup global constant for base currency: `MYR`.
- [x] Create `CurrencyConverter` utility using the `decimal` package.
