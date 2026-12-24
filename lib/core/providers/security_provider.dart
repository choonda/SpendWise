import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'shared_preferences_provider.dart';

class BiometricLockNotifier extends Notifier<bool> {
  static const String _prefsKey = 'biometric_lock_enabled';
  bool _hasUpdated = false;

  @override
  bool build() {
    _hasUpdated = false;
    final prefs = ref.watch(sharedPreferencesProvider);
    if (prefs != null) {
      return prefs.getBool(_prefsKey) ?? false;
    }
    _load();
    return false;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_prefsKey);
      if (saved != null && !_hasUpdated && ref.mounted) {
        state = saved;
      }
    } catch (_) {
      // Fallback to disabled
    }
  }

  Future<void> setEnabled(bool enabled) async {
    _hasUpdated = true;
    state = enabled;
    try {
      final prefs = ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, enabled);
    } catch (_) {
      // Ignore persistence errors
    }
  }
}

final biometricLockProvider =
    NotifierProvider<BiometricLockNotifier, bool>(BiometricLockNotifier.new);
