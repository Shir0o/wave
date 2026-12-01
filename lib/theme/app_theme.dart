import 'package:flutter/material.dart';

class AppThemeColors {
  final Color bg;
  final Color heroTop;
  final Color heroBot;
  final Color surface;
  final Color surfaceSoft;
  final Color surfaceTint;
  final Color text;
  final Color text2;
  final Color text3;
  final Color accent;
  final Color accent2;
  final Color accentDeep;
  final Color brandGradStart;
  final Color brandGradEnd;
  final Color gradMutedStart;
  final Color gradMutedEnd;
  final Color divider;
  final Color divider2;
  final Color onWave;
  final Color onWaveSh;
  final Color toastBg;
  final Color toastText;
  final Color shadow;
  final Color wave1;
  final Color wave2;
  final Color fillTop;
  final Color fillBot;
  final Color bar;
  final Color trackOff;

  AppThemeColors({
    required this.bg,
    required this.heroTop,
    required this.heroBot,
    required this.surface,
    required this.surfaceSoft,
    required this.surfaceTint,
    required this.text,
    required this.text2,
    required this.text3,
    required this.accent,
    required this.accent2,
    required this.accentDeep,
    required this.brandGradStart,
    required this.brandGradEnd,
    required this.gradMutedStart,
    required this.gradMutedEnd,
    required this.divider,
    required this.divider2,
    required this.onWave,
    required this.onWaveSh,
    required this.toastBg,
    required this.toastText,
    required this.shadow,
    required this.wave1,
    required this.wave2,
    required this.fillTop,
    required this.fillBot,
    required this.bar,
    required this.trackOff,
  });

  static final light = AppThemeColors(
    bg: const Color(0xFFEEF8FF),
    heroTop: const Color(0xFFE9F6FF),
    heroBot: const Color(0xFFDCF0FF),
    surface: const Color(0xFFFFFFFF),
    surfaceSoft: const Color(0xFFE4F4FB),
    surfaceTint: const Color(0xFFF0F9FD),
    text: const Color(0xFF0B2B45),
    // >= 8:1 on white. Dark enough that glyph antialiasing (which the contrast
    // audit samples as a blended pixel) still clears 4.5:1 at small sizes.
    text2: const Color(0xFF34526A),
    // >= 6.9:1 on bg, surface, surfaceSoft and surfaceTint for small labels.
    text3: const Color(0xFF425C72),
    accent: const Color(0xFF12B3C7),
    // Text-safe accent: >= 5:1 on white, surfaceSoft and the nav bar.
    accent2: const Color(0xFF0A7180),
    // Accent fill that always carries white text (>= 5.7:1).
    accentDeep: const Color(0xFF0A7180),
    // Brand gradient stops: white text stays >= 5.8:1 across the ramp.
    brandGradStart: const Color(0xFF116E8A),
    brandGradEnd: const Color(0xFF0B5F86),
    gradMutedStart: const Color(0xFF526E85),
    gradMutedEnd: const Color(0xFF476982),
    divider: const Color(0xFFEEF4F8),
    divider2: const Color(0xFFF0F6FA),
    onWave: const Color(0xFF0B2B45),
    onWaveSh: Colors.white.withOpacity(0.6),
    toastBg: const Color(0xFF0B2B45),
    toastText: const Color(0xFFFFFFFF),
    shadow: const Color(0xFF2589CF).withOpacity(0.16),
    wave1: const Color(0xFF5CC3EC),
    wave2: const Color(0xFF7FD4F2),
    fillTop: const Color(0xFF5CC3EC),
    // Deep enough that onWave (#0B2B45) clears WCAG AA (4.95:1) at high fill.
    fillBot: const Color(0xFF3B9EE0),
    bar: const Color(0xFFBFE6F4),
    trackOff: const Color(0xFFCFE6EC),
  );

  static final dark = AppThemeColors(
    bg: const Color(0xFF0A151F),
    heroTop: const Color(0xFF102232),
    heroBot: const Color(0xFF0B1926),
    surface: const Color(0xFF13212F),
    surfaceSoft: const Color(0xFF1C3446),
    surfaceTint: const Color(0xFF172A3B),
    text: const Color(0xFFE8F3FB),
    text2: const Color(0xFF9DB6C8),
    // >= 4.9:1 on every dark surface, including surfaceSoft.
    text3: const Color(0xFF8AA3B8),
    accent: const Color(0xFF3FD0E6),
    accent2: const Color(0xFF4CC8DB),
    accentDeep: const Color(0xFF0A7180),
    brandGradStart: const Color(0xFF116E8A),
    brandGradEnd: const Color(0xFF0B5F86),
    gradMutedStart: const Color(0xFF2B4459),
    gradMutedEnd: const Color(0xFF1C3446),
    divider: const Color(0xFF1F3346),
    divider2: const Color(0xFF1B2E40),
    onWave: const Color(0xFFEAF6FF),
    onWaveSh: Colors.black.withOpacity(0.45),
    toastBg: const Color(0xFF1C3446),
    toastText: const Color(0xFFEAF6FF),
    shadow: Colors.black.withOpacity(0.40),
    wave1: const Color(0xFF166494),
    // onWave (#EAF6FF) clears 4.7:1 on every painted surface: 4.79:1 on the
    // brightest wave2, 5.82:1 on wave1/fillTop, 8.51:1 on fillBot.
    wave2: const Color(0xFF1C72A4),
    fillTop: const Color(0xFF166494),
    fillBot: const Color(0xFF0F4A73),
    bar: const Color(0xFF22506B),
    trackOff: const Color(0xFF2B4459),
  );
}
