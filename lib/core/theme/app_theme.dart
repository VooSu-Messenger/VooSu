import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class AppColors {
  static const bg = Color(0xFF0E1621);
  static const surface = Color(0xFF17212B);
  static const surfaceAlt = Color(0xFF242F3D);
  static const accent = Color(0xFF2AABEE);
  static const accentPressed = Color(0xFF229ED9);
  static const text = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF708499);
  static const hint = Color(0xFF6D7F8F);
  static const divider = Color(0xFF1C2733);
  static const error = Color(0xFFE53935);
  static const online = Color(0xFF4DCD5E);
}

abstract final class AppFonts {
  static const family = 'Inter';
}

abstract final class AppTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: AppColors.text,
      secondary: AppColors.accent,
      onSecondary: AppColors.text,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textSecondary,
      error: AppColors.error,
      onError: AppColors.text,
      outline: AppColors.divider,
    );

    final base = ThemeData.dark().textTheme.apply(
      fontFamily: AppFonts.family,
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    );

    TextStyle weight(
      TextStyle? style, {
      FontWeight fontWeight = FontWeight.w600,
      double? letterSpacing,
    }) {
      return (style ?? const TextStyle()).copyWith(
        fontFamily: AppFonts.family,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        color: AppColors.text,
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: AppFonts.family,
      scaffoldBackgroundColor: AppColors.bg,
      canvasColor: AppColors.bg,
      dividerColor: AppColors.divider,
      textTheme: base.copyWith(
        displayLarge: weight(
          base.displayLarge,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.5,
        ),
        displayMedium: weight(
          base.displayMedium,
          fontWeight: FontWeight.w700,
          letterSpacing: -1,
        ),
        displaySmall: weight(base.displaySmall, fontWeight: FontWeight.w700),
        headlineLarge: weight(
          base.headlineLarge,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
        ),
        headlineMedium: weight(base.headlineMedium),
        headlineSmall: weight(base.headlineSmall),
        titleLarge: weight(base.titleLarge),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: weight(base.titleLarge).copyWith(color: AppColors.text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        hintStyle: const TextStyle(color: AppColors.hint),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.text,
          disabledBackgroundColor: AppColors.surfaceAlt,
          disabledForegroundColor: AppColors.hint,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: AppFonts.family,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          textStyle: const TextStyle(
            fontFamily: AppFonts.family,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
      ),
    );
  }
}
