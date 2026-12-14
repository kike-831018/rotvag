//lib/app/theme.dart

import 'package:material_ui/material_ui.dart';

class AppColors {
  static const primary = Color(0xFF0B2749);
  static const secondary = Color(0xFFFF8C00);
  static const accent = Color(0xFF2D6A4F);
  static const text = Color(0xFF333333);
  static const textLight = Color(0xFFF5F5F5);
  static const background = Color(0xFFF5F5F5);
  static const error = Color(0xFFA12622);
  static const errorSoft = Color(0xFFFFF3F3);
  static const success = Color(0xFF176B3A);
  static const successSoft = Color(0xFFE8F5EC);
  static const border = Color(0xFFD9E0E8);
  static const surfaceMuted = Color(0xFFF5F7FA);
  static const brandDeep = Color(0xFF003366);
  static const shadow = Color(0x1A0B2749);
  static const shadowMedium = Color(0x260B2749);
}

const kRadius = 10.0;

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.secondary,
    onSecondary: AppColors.primary,
    tertiary: AppColors.accent,
    error: AppColors.error,
    errorContainer: AppColors.errorSoft,
    surface: Colors.white,
    surfaceContainerLow: AppColors.surfaceMuted,
    outline: AppColors.border,
  );
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(5),
    borderSide: const BorderSide(color: AppColors.border),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Helvetica',
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    drawerTheme: const DrawerThemeData(scrimColor: Colors.black54),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 3,
      shadowColor: AppColors.text,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 3,
      shadowColor: AppColors.shadow,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadius),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.bold),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadius),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadius),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.secondary, width: 2),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.accent : null,
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border),
  );
}
