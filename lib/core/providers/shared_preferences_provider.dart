import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the preloaded [SharedPreferences] instance when provided in `main()`.
/// Nullable so simple widget tests without overrides still work cleanly.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);
