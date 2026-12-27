import 'package:flutter/material.dart';

/// Palet "Heritage Garage": hijau tua, kuningan, dan gading hangat.
class AppColors {
  const AppColors._();

  static const Color heritageGreen = Color(0xFF1F3B34);
  static const Color primaryContainer = Color(0xFFD3E6DE);
  static const Color onPrimaryContainer = Color(0xFF0B241E);

  static const Color brass = Color(0xFF8C6A2F);
  static const Color brassContainer = Color(0xFFF3E3C3);
  static const Color onBrassContainer = Color(0xFF2D1F05);

  static const Color steel = Color(0xFF3E5B6A);

  static const Color ivory = Color(0xFFFAF6EE);
  static const Color surface = Color(0xFFFFFDF8);
  static const Color surfaceLow = Color(0xFFF7F2E9);
  static const Color surfaceContainer = Color(0xFFF1EBE0);
  static const Color surfaceHigh = Color(0xFFEBE4D8);
  static const Color surfaceHighest = Color(0xFFE6DED1);

  static const Color ink = Color(0xFF23211D);
  static const Color inkMuted = Color(0xFF5F584D);
  static const Color outline = Color(0xFF9C9384);
  static const Color outlineVariant = Color(0xFFDCD3C3);

  static const Color brick = Color(0xFFA33A28);
  static const Color brickContainer = Color(0xFFFFDAD3);
  static const Color onBrickContainer = Color(0xFF410A00);

  static const Color snack = Color(0xFF2B2A26);

  // Badge status listing.
  static const Color availableBg = Color(0xFFD9EBE1);
  static const Color availableFg = Color(0xFF17523C);
  static const Color soldBg = Color(0xFFE8E2D7);
  static const Color soldFg = Color(0xFF5A5348);
}

class AppTheme {
  const AppTheme._();

  static const ColorScheme _colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.heritageGreen,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
    secondary: AppColors.brass,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.brassContainer,
    onSecondaryContainer: AppColors.onBrassContainer,
    tertiary: AppColors.steel,
    onTertiary: Colors.white,
    error: AppColors.brick,
    onError: Colors.white,
    errorContainer: AppColors.brickContainer,
    onErrorContainer: AppColors.onBrickContainer,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.inkMuted,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF33302B),
    onInverseSurface: Color(0xFFF7F1E6),
    inversePrimary: Color(0xFFB7CCC3),
    surfaceTint: AppColors.heritageGreen,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: AppColors.surfaceLow,
    surfaceContainer: AppColors.surfaceContainer,
    surfaceContainerHigh: AppColors.surfaceHigh,
    surfaceContainerHighest: AppColors.surfaceHighest,
  );

  static ThemeData light() {
    final base = ThemeData(colorScheme: _colorScheme, useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.ivory,
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      appBarTheme: const AppBarThemeData(
        backgroundColor: AppColors.ivory,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        hintStyle: const TextStyle(
          color: Color(0xFF928B7E),
          fontWeight: FontWeight.w400,
        ),
        labelStyle: const TextStyle(color: AppColors.inkMuted),
        floatingLabelStyle: const TextStyle(
          color: AppColors.heritageGreen,
          fontWeight: FontWeight.w600,
        ),
        helperStyle: const TextStyle(color: AppColors.inkMuted, fontSize: 12),
        helperMaxLines: 2,
        errorMaxLines: 2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.heritageGreen,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.brick),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.brick, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: AppColors.outlineVariant),
          foregroundColor: AppColors.heritageGreen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.heritageGreen,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        height: 70,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? AppColors.heritageGreen : AppColors.inkMuted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.heritageGreen : AppColors.inkMuted,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.snack,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          height: 1.35,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        contentTextStyle: const TextStyle(
          fontSize: 14,
          height: 1.45,
          color: AppColors.inkMuted,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.heritageGreen,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.heritageGreen,
        textColor: AppColors.ink,
      ),
    );
  }
}
