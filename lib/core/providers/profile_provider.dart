import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'shared_preferences_provider.dart';

class UsernameNotifier extends Notifier<String> {
  static const String _prefsKey = 'profile_username';
  bool _hasUpdated = false;

  @override
  String build() {
    _hasUpdated = false;
    final prefs = ref.watch(sharedPreferencesProvider);
    if (prefs != null) {
      final saved = prefs.getString(_prefsKey);
      if (saved != null && saved.isNotEmpty) {
        return saved;
      }
      return 'Choon Da';
    }
    _loadUsername();
    return 'Choon Da';
  }

  Future<void> _loadUsername() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && saved.isNotEmpty && !_hasUpdated && ref.mounted) {
        state = saved;
      }
    } catch (_) {
      // Fallback
    }
  }

  Future<void> updateUsername(String newName) async {
    _hasUpdated = true;
    state = newName;
    try {
      final prefs = ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, newName);
    } catch (_) {
      // Fallback
    }
  }
}

final usernameProvider = NotifierProvider<UsernameNotifier, String>(UsernameNotifier.new);
