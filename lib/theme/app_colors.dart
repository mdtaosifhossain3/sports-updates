import 'package:flutter/material.dart';

/// Central colour tokens.
///
/// The visual language follows a royal-blue header, white cards on a soft
/// blue-grey canvas, a yellow highlight for active states and green for
/// "live". Use [AppPalette] (via `context.palette`) for anything that must
/// adapt to light / dark mode.
class AppColors {
  AppColors._();

  // ─── Brand ────────────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF2234D4);
  static const Color primaryDeep = Color(0xFF1626A8);
  static const Color primaryLight = Color(0xFF3B4EEA);
  static const Color accent = Color(0xFFFFC928);
  static const Color live = Color(0xFF16B364);
  static const Color danger = Color(0xFFEF4444);
  static const Color win = Color(0xFF16B364);
  static const Color draw = Color(0xFF94A3B8);
  static const Color loss = Color(0xFFEF4444);
  static const Color yellowCard = Color(0xFFFACC15);
  static const Color redCard = Color(0xFFDC2626);
  static const Color pitch = Color(0xFF3FAE5A);
  static const Color pitchDark = Color(0xFF2F9A4B);

  static const Color white = Colors.white;
  static const Color white70 = Colors.white70;
  static const Color white54 = Colors.white54;
  static const Color transparent = Colors.transparent;

  // ─── Legacy tokens (still used by the auth page) ──────────────────────────
  static const Color brandSeed = primary;
  static const Color brandGreen = primary;
  static const Color brandGreenDeep = primaryDeep;
  static const Color brandGreenMid = primaryLight;
  static const Color formError = Color(0xFFEF5350);
  static const Color darkBackground = Color(0xFF0A1238);
  static const Color darkSurface = Color(0xFF111A4A);
  static const Color darkSurfaceVariant = Color(0xFF0D1640);
  static const Color darkBorder = Color(0xFF26337A);
  static const Color darkTextSecondary = Color(0xFF9AA6D6);
  static const Color darkShadow = Colors.black;
  static const Color infoBlue = Color(0xFF1E88E5);
}

/// Surface + text colours that change with brightness.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color canvas;
  final Color card;
  final Color cardAlt;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color textFaint;
  final Color chip;

  const AppPalette({
    required this.canvas,
    required this.card,
    required this.cardAlt,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.chip,
  });

  static const light = AppPalette(
    canvas: Color(0xFFF2F4FA),
    card: Color(0xFFFFFFFF),
    cardAlt: Color(0xFFF5F7FC),
    border: Color(0xFFE6E9F2),
    text: Color(0xFF111735),
    textMuted: Color(0xFF6B7392),
    textFaint: Color(0xFFA3AAC2),
    chip: Color(0xFFEEF0F8),
  );

  static const dark = AppPalette(
    canvas: Color(0xFF0B0F24),
    card: Color(0xFF151B36),
    cardAlt: Color(0xFF1B2242),
    border: Color(0xFF242C50),
    text: Color(0xFFF1F3FB),
    textMuted: Color(0xFF9AA2C2),
    textFaint: Color(0xFF5F6890),
    chip: Color(0xFF20284A),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardAlt: Color.lerp(cardAlt, other.cardAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textFaint: Color.lerp(textFaint, other.textFaint, t)!,
      chip: Color.lerp(chip, other.chip, t)!,
    );
  }
}

extension PaletteX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
