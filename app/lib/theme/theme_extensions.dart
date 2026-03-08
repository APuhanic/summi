import 'package:flutter/material.dart';

import 'app_colors_extension.dart';

extension ThemeContextExtension on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  AppColorsExtension get appColors => Theme.of(this).extension<AppColorsExtension>()!;
}
