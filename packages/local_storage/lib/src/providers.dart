import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'drift/database.dart';
import 'preferences/app_preferences.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
AppDatabase localDatabase(Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
}

@Riverpod(keepAlive: true)
Future<AppPreferences> appPreferences(Ref ref) async {
  final prefs = await SharedPreferences.getInstance();
  return AppPreferences(prefs);
}

@Riverpod(keepAlive: true)
class ThemeModeNotifier extends _$ThemeModeNotifier {
  @override
  ThemeMode build() {
    final prefs = ref.watch(appPreferencesProvider).requireValue;
    return prefs.getThemeMode();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = ref.read(appPreferencesProvider).requireValue;
    await prefs.setThemeMode(mode);
    state = mode;
  }
}
