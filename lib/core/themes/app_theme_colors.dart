import 'package:material_ui/material_ui.dart';
import 'package:tikdone_app/core/values/colors.dart';

extension AppThemeColors on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  Color get appBackgroundColor => Theme.of(this).scaffoldBackgroundColor;

  Color get appCardColor => Theme.of(this).cardColor;

  Color get appTextColor =>
      isDarkMode ? AppColors.textMainDark : AppColors.textMainLight;

  Color get appMutedTextColor =>
      isDarkMode ? AppColors.textMutedDark : AppColors.textMutedLight;
}
