import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dompetku/core/theme/app_colors.dart';
import 'package:dompetku/core/theme/app_theme.dart';

void main() {
  test('light theme uses design tokens', () {
    final theme = AppTheme.light();
    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.scaffoldBackgroundColor, AppColors.lightBackground);
    expect(theme.colorScheme.surface, AppColors.lightSurface);
    expect(theme.colorScheme.onSurface, AppColors.lightTextPrimary);
    expect(theme.extension<AppStatusColors>()?.danger, AppColors.danger);
  });

  test('dark theme uses design tokens', () {
    final theme = AppTheme.dark();
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, AppColors.darkPrimary);
    expect(theme.scaffoldBackgroundColor, AppColors.darkBackground);
    expect(theme.colorScheme.surface, AppColors.darkSurface);
    expect(theme.extension<AppStatusColors>()?.savings, AppColors.savings);
  });
}
