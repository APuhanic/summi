import 'package:flutter/material.dart';

class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  const AppColorsExtension({
    required this.income,
    required this.expense,
    required this.transfer,
    required this.warning,
  });

  final Color income;
  final Color expense;
  final Color transfer;
  final Color warning;

  static const light = AppColorsExtension(
    income: Color(0xFF2E7D32),
    expense: Color(0xFFC62828),
    transfer: Color(0xFF1565C0),
    warning: Color(0xFFEF6C00),
  );

  static const dark = AppColorsExtension(
    income: Color(0xFF66BB6A),
    expense: Color(0xFFEF5350),
    transfer: Color(0xFF42A5F5),
    warning: Color(0xFFFFA726),
  );

  @override
  AppColorsExtension copyWith({
    Color? income,
    Color? expense,
    Color? transfer,
    Color? warning,
  }) {
    return AppColorsExtension(
      income: income ?? this.income,
      expense: expense ?? this.expense,
      transfer: transfer ?? this.transfer,
      warning: warning ?? this.warning,
    );
  }

  @override
  AppColorsExtension lerp(AppColorsExtension? other, double t) {
    if (other is! AppColorsExtension) return this;
    return AppColorsExtension(
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}
