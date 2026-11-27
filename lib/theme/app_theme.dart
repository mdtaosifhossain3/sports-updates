import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Bundled font families (see `assets/fonts`).
class AppFonts {
  AppFonts._();

  /// Body copy, labels, tables.
  static const body = 'Inter';

  /// Headings, scores, tabs and other display text.
  static const display = 'Poppins';

  static TextStyle heading(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? height,
    double letterSpacing = -0.2,
  }) => TextStyle(
    fontFamily: display,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final p = isDark ? AppPalette.dark : AppPalette.light;

    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: brightness,
        ).copyWith(
          primary: isDark ? AppColors.primaryLight : AppColors.primary,
          secondary: AppColors.accent,
          surface: p.card,
          onSurface: p.text,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: p.canvas,
      extensions: [p],
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? p.cardAlt : const Color(0xFF111735),
        contentTextStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.card,
        surfaceTintColor: AppColors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: 0.12),
        height: 68,
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : p.textFaint,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: AppFonts.display,
            fontSize: 11.5,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : p.textMuted,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
    );

    TextStyle? display(TextStyle? s) =>
        s?.copyWith(fontFamily: AppFonts.display, letterSpacing: -0.2);

    final t = base.textTheme.apply(
      fontFamily: AppFonts.body,
      bodyColor: p.text,
      displayColor: p.text,
    );
    return base.copyWith(
      textTheme: t.copyWith(
        displayLarge: display(t.displayLarge),
        displayMedium: display(t.displayMedium),
        displaySmall: display(t.displaySmall),
        headlineLarge: display(t.headlineLarge),
        headlineMedium: display(t.headlineMedium),
        headlineSmall: display(t.headlineSmall),
        titleLarge: display(t.titleLarge),
        titleMedium: display(t.titleMedium),
      ),
    );
  }
}
