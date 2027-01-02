import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/ui/bars.dart' show barTitle;
import 'package:rbc_flutter_professional/ui/colors.dart';

class AppTheme {
  AppTheme._();

  /// এখনকার মোডের থিম ([C.theme])
  static ThemeData get now {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      fontFamilyFallback: const ['Kalpurush'],
      scaffoldBackgroundColor: RbcColors.surface,
      colorScheme: ColorScheme.light(
        primary: RbcColors.primary,
        secondary: RbcColors.accent,
        surface: RbcColors.surface,
        onPrimary: RbcColors.surface,
        onSecondary: RbcColors.primary,
        onSurface: RbcColors.primary,
        error: RbcColors.primary,
        onError: RbcColors.surface,
      ),
    );

    return base.copyWith(
      // TopBar-এর ফেরত বোতামের মতোই
      actionIconTheme: ActionIconThemeData(backButtonIconBuilder: (_) => const Icon(Icons.arrow_back_rounded)),
      appBarTheme: AppBarTheme(
        backgroundColor: RbcColors.deep,
        foregroundColor: RbcColors.onDeep,
        centerTitle: false,
        titleSpacing: 6,
        scrolledUnderElevation: 0,
        elevation: 0,
        titleTextStyle: barTitle,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: RbcColors.deep,
        contentTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: const ['Kalpurush'],
          color: RbcColors.onDeep,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(side: BorderSide(color: RbcColors.primary.withOpacity(.2))),
      cardTheme: CardThemeData(
        color: RbcColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: RbcColors.button,
          foregroundColor: RbcColors.onDeep,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontFamily: 'Inter', fontFamilyFallback: ['Kalpurush'], fontWeight: FontWeight.w900),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: RbcColors.primary,
          side: BorderSide(color: RbcColors.primary.withOpacity(.25)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontFamily: 'Inter', fontFamilyFallback: ['Kalpurush'], fontWeight: FontWeight.w900),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RbcColors.surface,
        hintStyle: TextStyle(color: RbcColors.primary.withOpacity(.55)),
        labelStyle: TextStyle(color: RbcColors.primary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: RbcColors.primary.withOpacity(.16)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: RbcColors.primary.withOpacity(.16)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: RbcColors.primary, width: 1.4),
        ),
      ),
    );
  }
}
