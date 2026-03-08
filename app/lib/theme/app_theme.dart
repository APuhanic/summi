import 'package:flutter/material.dart';

import 'app_colors_extension.dart';

abstract final class AppTheme {
  static const _seedColor = Colors.indigo;

  static ThemeData light() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: Brightness.light,
      ),
      useMaterial3: true,
      extensions: const [AppColorsExtension.light],
    );
  }

  static ThemeData dark() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
      extensions: const [AppColorsExtension.dark],
    );
  }
}
