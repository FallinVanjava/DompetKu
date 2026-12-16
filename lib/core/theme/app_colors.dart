import 'package:material_ui/material_ui.dart';

/// Design tokens from docs/DESIGN.md and the FigCraft mobile design.
abstract final class AppColors {
  static const primary = Color(0xFF11755B);
  static const primaryDark = Color(0xFF0A5440);
  static const primaryTint = Color(0xFFE6F2EE);
  static const lightBackground = Color(0xFFF2F6F3);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceMuted = Color(0xFFF4F7F5);
  static const lightTextPrimary = Color(0xFF14221C);
  static const lightTextSecondary = Color(0xFF66746C);
  static const lightBorder = Color(0xFFE3EAE6);

  static const darkPrimary = Color(0xFF67B995);
  static const darkBackground = Color(0xFF101713);
  static const darkSurface = Color(0xFF19221C);
  static const darkSurfaceMuted = Color(0xFF222D25);
  static const darkTextPrimary = Color(0xFFF0F5F1);
  static const darkTextSecondary = Color(0xFFA5B2A8);
  static const darkBorder = Color(0xFF303D34);

  static const success = Color(0xFF23865D);
  static const warning = Color(0xFFC58A2B);
  static const danger = Color(0xFFC54D4D);
  static const dangerTint = Color(0xFFF9E7E7);
  static const savings = Color(0xFF4F8EBA);
  static const savingsDark = Color(0xFF407296);
  static const savingsTint = Color(0xFFE8F1F6);

  /// Latar kartu sekunder, mengikuti desain FigCraft.
  static Color mutedSurface(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
      ? lightSurfaceMuted
      : darkSurfaceMuted;

  static Color savingsTintFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
      ? savingsTint
      : savings.withValues(alpha: 0.16);

  /// Blue text/icon for the savings tint background.
  static Color savingsOn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
      ? savingsDark
      : const Color(0xFF9CCBE6);

  static Color dangerTintFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
      ? dangerTint
      : danger.withValues(alpha: 0.16);
}

/// Status colors that are not part of [ColorScheme].
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({
    required this.success,
    required this.warning,
    required this.danger,
    required this.savings,
  });

  final Color success;
  final Color warning;
  final Color danger;
  final Color savings;

  @override
  AppStatusColors copyWith({
    Color? success,
    Color? warning,
    Color? danger,
    Color? savings,
  }) {
    return AppStatusColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      savings: savings ?? this.savings,
    );
  }

  @override
  AppStatusColors lerp(AppStatusColors? other, double t) {
    if (other == null) return this;
    return AppStatusColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      savings: Color.lerp(savings, other.savings, t)!,
    );
  }
}
