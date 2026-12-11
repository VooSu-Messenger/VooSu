import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:voosu/core/theme/surface_tokens.dart';

abstract final class AppColors {
  static const bgRail = Color(0xFF1A1D23);
  static const bg = bgRail;
  static const bgList = Color(0xFF21262E);
  static const bgChat = Color(0xFF272C35);
  static const bgElevated = Color(0xFF2E3540);
  static const surfaceAlt = bgElevated;
  static const accent = Color(0xFF2AABEE);
  static const bubbleMine = Color(0xFF2B5278);
  static const bubblePeer = Color(0xFF1E2530);
  static const text = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF8DA2B5);
  static const hint = Color(0xFF6D7F8F);
  static const divider = Color(0xFF171A21);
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
      surface: AppColors.bgList,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textSecondary,
      error: AppColors.error,
      onError: AppColors.text,
      outline: AppColors.divider,
      primaryContainer: AppColors.bubbleMine,
      onPrimaryContainer: AppColors.text,
      surfaceContainerHighest: AppColors.bubblePeer,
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
      scaffoldBackgroundColor: AppColors.bgChat,
      canvasColor: AppColors.bgChat,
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
        titleMedium: weight(base.titleMedium, fontWeight: FontWeight.w600),
        bodyLarge: base.bodyLarge?.copyWith(fontFamily: AppFonts.family),
        bodyMedium: base.bodyMedium?.copyWith(fontFamily: AppFonts.family),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bgChat,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: weight(base.titleLarge).copyWith(color: AppColors.text),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.bgRail,
        indicatorColor: AppColors.accent.withValues(alpha: 0.2),
        labelTextStyle: WidgetStatePropertyAll(
          base.labelSmall?.copyWith(color: AppColors.textSecondary),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.accent : AppColors.textSecondary,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        hintStyle: const TextStyle(color: AppColors.hint),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: SurfaceTokens.mdRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: SurfaceTokens.mdRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: SurfaceTokens.mdRadius,
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: SurfaceTokens.mdRadius,
          borderSide: BorderSide.none,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          mouseCursor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return SystemMouseCursors.basic;
            }
            return SystemMouseCursors.click;
          }),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        mouseCursor: WidgetStateMouseCursor.clickable,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.text,
              disabledBackgroundColor: AppColors.bgElevated,
              disabledForegroundColor: AppColors.hint,
              minimumSize: const Size(64, 48),
              shape: RoundedRectangleBorder(
                borderRadius: SurfaceTokens.mdRadius,
              ),
              textStyle: const TextStyle(
                fontFamily: AppFonts.family,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ).copyWith(
              mouseCursor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return SystemMouseCursors.basic;
                }
                return SystemMouseCursors.click;
              }),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              foregroundColor: AppColors.accent,
              textStyle: const TextStyle(
                fontFamily: AppFonts.family,
                fontWeight: FontWeight.w600,
              ),
            ).copyWith(
              mouseCursor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return SystemMouseCursors.basic;
                }
                return SystemMouseCursors.click;
              }),
            ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.text,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: SurfaceTokens.mdRadius),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.bgElevated,
        contentTextStyle: const TextStyle(color: AppColors.text),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: SurfaceTokens.mdRadius),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.bgList,
        shape: RoundedRectangleBorder(
          borderRadius: SurfaceTokens.lgRadius,
          side: const BorderSide(color: AppColors.divider),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.bgElevated,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: SurfaceTokens.mdRadius),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
