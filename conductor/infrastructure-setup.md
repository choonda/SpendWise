# Plan: Infrastructure Setup - Project Initialization

## Objective
Initialize the base Flutter project, configure necessary dependencies, and establish the core folder architecture.

## Key Files & Context
- `pubspec.yaml`
- `docs/tasks/infrastructure-setup.md`

## Implementation Steps
1. **Initialize Flutter:** Run `flutter create --org com.moneytracker --project-name money_tracker .` in the project root.
2. **Configure Dependencies:** Update `pubspec.yaml` to include the following packages:
   - `supabase_flutter`
   - `riverpod`
   - `flutter_riverpod`
   - `decimal`
   - `sqflite`
   - `path`
   - `home_widget`
   - `quick_actions`
   - `fl_chart`
   - `firebase_messaging`
3. **Setup Folder Structure:** Create the foundational directories:
   - `lib/core/`
   - `lib/features/`
   - `lib/shared/`
4. **Update Progress:** Mark the tasks under "1. Project Initialization" as complete in `docs/tasks/infrastructure-setup.md`.

## Verification & Testing
- Run `flutter pub get` to ensure all dependencies resolve correctly.
- Verify the directory structure exists as specified.
- Run `flutter analyze` to ensure the base code has no static analysis issues.
