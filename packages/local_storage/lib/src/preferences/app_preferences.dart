import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  const AppPreferences(this._prefs);
  final SharedPreferences _prefs;

  static const _themeModeKey = 'theme_mode';
  static const _onboardingCompleteKey = 'onboarding_complete';

  Future<String?> getLastSyncTimestamp(String entity) async {
    return _prefs.getString('last_sync_$entity');
  }

  Future<void> setLastSyncTimestamp(String entity, String ts) async {
    await _prefs.setString('last_sync_$entity', ts);
  }

  ThemeMode getThemeMode() {
    final value = _prefs.getString(_themeModeKey);
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_themeModeKey, mode.name);
  }

  bool get isOnboardingComplete =>
      _prefs.getBool(_onboardingCompleteKey) ?? false;

  Future<void> setOnboardingComplete({required bool value}) async {
    await _prefs.setBool(_onboardingCompleteKey, value);
  }
}
