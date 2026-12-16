import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const radiusCard = 20.0;
  static const radiusControl = 16.0;
  static const spacing = 4.0;
  static const pagePadding = 20.0;

  static ThemeData light() => _build(
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: AppColors.primaryTint,
      onPrimaryContainer: AppColors.primary,
      secondary: AppColors.savings,
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: AppColors.savingsTint,
      onSecondaryContainer: AppColors.savings,
      tertiary: AppColors.warning,
      onTertiary: Color(0xFFFFFFFF),
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightTextPrimary,
      onSurfaceVariant: AppColors.lightTextSecondary,
      outline: AppColors.lightBorder,
      outlineVariant: AppColors.lightBorder,
      error: AppColors.danger,
      onError: Color(0xFFFFFFFF),
      scrim: Colors.black,
    ),
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    surfaceMuted: AppColors.lightSurfaceMuted,
    scaffoldBackground: AppColors.lightBackground,
    statusColors: const AppStatusColors(
      success: AppColors.success,
      warning: AppColors.warning,
      danger: AppColors.danger,
      savings: AppColors.savings,
    ),
  );

  static ThemeData dark() => _build(
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.darkPrimary,
      onPrimary: AppColors.darkBackground,
      primaryContainer: AppColors.darkSurfaceMuted,
      onPrimaryContainer: AppColors.darkPrimary,
      secondary: AppColors.savings,
      onSecondary: AppColors.darkBackground,
      secondaryContainer: Color(0xFF1E2E28),
      onSecondaryContainer: Color(0xFF9FD3EA),
      tertiary: AppColors.warning,
      onTertiary: AppColors.darkBackground,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkTextPrimary,
      onSurfaceVariant: AppColors.darkTextSecondary,
      outline: AppColors.darkBorder,
      outlineVariant: AppColors.darkBorder,
      error: AppColors.danger,
      onError: Color(0xFFFFFFFF),
      scrim: Colors.black,
    ),
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    surfaceMuted: AppColors.darkSurfaceMuted,
    scaffoldBackground: AppColors.darkBackground,
    statusColors: const AppStatusColors(
      success: AppColors.success,
      warning: AppColors.warning,
      danger: AppColors.danger,
      savings: AppColors.savings,
    ),
  );

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme colorScheme,
    required Color textPrimary,
    required Color textSecondary,
    required Color surfaceMuted,
    required Color scaffoldBackground,
    required AppStatusColors statusColors,
  }) {
    final textTheme = _baseTextTheme(brightness).copyWith(
      bodyMedium: _baseTextTheme(brightness).bodyMedium
          ?.copyWith(color: textPrimary, fontSize: 14, height: 1.4),
      bodySmall: _baseTextTheme(brightness).bodySmall
          ?.copyWith(color: textSecondary, fontSize: 12),
      labelLarge: _baseTextTheme(brightness).labelLarge
          ?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
      titleMedium: _baseTextTheme(brightness).titleMedium?.copyWith(
        color: textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: _baseTextTheme(brightness).titleLarge?.copyWith(
        color: textPrimary,
        fontSize: 24,
        fontWeight: FontWeight.w700,
      ),
      headlineMedium: _baseTextTheme(brightness).headlineMedium?.copyWith(
        color: textPrimary,
        fontSize: 30,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[statusColors],
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: BorderSide(color: colorScheme.outline),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          side: BorderSide(color: colorScheme.outline),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        height: 72,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.onSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.surface,
        ),
      ),
      dividerTheme: DividerThemeData(color: colorScheme.outline, space: 1),
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.adaptivePlatformDensity,
    );
  }

  static TextTheme _baseTextTheme(Brightness brightness) =>
      Typography.material2021(platform: TargetPlatform.android).englishLike
          .apply(
            bodyColor: brightness == Brightness.light
                ? AppColors.lightTextPrimary
                : AppColors.darkTextPrimary,
            displayColor: brightness == Brightness.light
                ? AppColors.lightTextPrimary
                : AppColors.darkTextPrimary,
          );
}
