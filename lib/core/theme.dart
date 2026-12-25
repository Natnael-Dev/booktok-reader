import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'settings.dart';

/// Design tokens for BookTok.
/// Pure black, calm, iPhone-soft Zen foundation.
@immutable
class Tokens extends ThemeExtension<Tokens> {
  const Tokens({
    this.bg = const Color(0xFF000000),
    this.surface = const Color(0xFF121212),
    this.raised = const Color(0xFF1C1C1E),
    this.thumb = const Color(0xFF3A3A3C),
    this.ink = const Color(0xFFF5F5F7),
    this.muted = const Color(0x9EFFFFFF),
    this.line = const Color(0x1AFFFFFF),
    this.accent = const Color(0xFF2D6BFF),
    this.onAccent = Colors.white,
    this.radius = 20.0,
    this.dark = true,
    this.zen = true,
    Color? surfaceSolid,
    Color? glassCard,
    Color? glassFloat,
    Color? edge,
    Color? edgeFloat,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accentText,
    Color? accentTint,
    Color? accentPressed,
    Color? success,
    Color? warning,
    Color? error,
    Color? ambientGlow,
    Color? heatmapEmpty,
    Color? heatmap1,
    Color? heatmap2,
    Color? heatmap3,
    Color? heatmap4,
    Color? settingsTileBlue,
    Color? settingsTileOrange,
    Color? settingsTileRed,
    Color? settingsTileGreen,
    Color? settingsTileIndigo,
    Color? settingsTileTeal,
    Color? settingsTileGrey,
  })  : surfaceSolid = surfaceSolid ?? const Color(0xFF121212),
        glassCard = glassCard ?? const Color(0x0FFFFFFF), // white 6%
        glassFloat = glassFloat ?? const Color(0x991C1C1E), // #1C1C1E 60%
        edge = edge ?? const Color(0x1AFFFFFF), // white 10%
        edgeFloat = edgeFloat ?? const Color(0x1FFFFFFF), // white 12%
        textPrimary = textPrimary ?? const Color(0xFFF5F5F7),
        textSecondary = textSecondary ?? const Color(0x9EFFFFFF), // white 62%
        textTertiary = textTertiary ?? const Color(0x66FFFFFF), // white 40%
        accentText = accentText ?? const Color(0xFF5B8DFF),
        accentTint = accentTint ?? const Color(0x292D6BFF), // #2D6BFF 16%
        accentPressed = accentPressed ?? const Color(0xFF2459D6),
        success = success ?? const Color(0xFF30D158),
        warning = warning ?? const Color(0xFFFFB340),
        error = error ?? const Color(0xFFFF453A),
        ambientGlow = ambientGlow ?? const Color(0x242D6BFF), // 14%
        heatmapEmpty = heatmapEmpty ?? const Color(0x0FFFFFFF), // 6%
        heatmap1 = heatmap1 ?? const Color(0x4D2D6BFF), // 30%
        heatmap2 = heatmap2 ?? const Color(0x8C2D6BFF), // 55%
        heatmap3 = heatmap3 ?? const Color(0xCC2D6BFF), // 80%
        heatmap4 = heatmap4 ?? const Color(0xFF2D6BFF),
        settingsTileBlue = settingsTileBlue ?? const Color(0xFF2D6BFF),
        settingsTileOrange = settingsTileOrange ?? const Color(0xFFFF9F0A),
        settingsTileRed = settingsTileRed ?? const Color(0xFFFF453A),
        settingsTileGreen = settingsTileGreen ?? const Color(0xFF30D158),
        settingsTileIndigo = settingsTileIndigo ?? const Color(0xFF5E5CE6),
        settingsTileTeal = settingsTileTeal ?? const Color(0xFF40C8E0),
        settingsTileGrey = settingsTileGrey ?? const Color(0xFF8E8E93);

  // Legacy field names preserved for backwards-compatibility
  final Color bg;
  final Color surface;
  final Color raised;
  final Color thumb;
  final Color ink;
  final Color muted;
  final Color line;
  final Color accent;
  final Color onAccent;
  final double radius;
  final bool dark;
  final bool zen;

  // New Zen design tokens
  final Color surfaceSolid;
  final Color glassCard;
  final Color glassFloat;
  final Color edge;
  final Color edgeFloat;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accentText;
  final Color accentTint;
  final Color accentPressed;
  final Color success;
  final Color warning;
  final Color error;
  final Color ambientGlow;
  final Color heatmapEmpty;
  final Color heatmap1;
  final Color heatmap2;
  final Color heatmap3;
  final Color heatmap4;

  // Settings tile palette
  final Color settingsTileBlue;
  final Color settingsTileOrange;
  final Color settingsTileRed;
  final Color settingsTileGreen;
  final Color settingsTileIndigo;
  final Color settingsTileTeal;
  final Color settingsTileGrey;

  // Radii tokens
  static const double radiusControl = 14.0;
  static const double radiusCard = 20.0;
  static const double radiusHero = 28.0;
  static const double radiusSheet = 28.0;
  static const double radiusPill = 999.0;

  BorderRadius get br => BorderRadius.circular(radius);

  /// The hairline around cards; zen drops hard borders.
  BoxBorder? get hair => null;

  static Tokens of(BuildContext context) => Theme.of(context).extension<Tokens>()!;

  @override
  Tokens copyWith({
    Color? bg,
    Color? surface,
    Color? raised,
    Color? thumb,
    Color? ink,
    Color? muted,
    Color? line,
    Color? accent,
    Color? onAccent,
    double? radius,
    bool? dark,
    bool? zen,
    Color? surfaceSolid,
    Color? glassCard,
    Color? glassFloat,
    Color? edge,
    Color? edgeFloat,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accentText,
    Color? accentTint,
    Color? accentPressed,
    Color? success,
    Color? warning,
    Color? error,
    Color? ambientGlow,
    Color? heatmapEmpty,
    Color? heatmap1,
    Color? heatmap2,
    Color? heatmap3,
    Color? heatmap4,
    Color? settingsTileBlue,
    Color? settingsTileOrange,
    Color? settingsTileRed,
    Color? settingsTileGreen,
    Color? settingsTileIndigo,
    Color? settingsTileTeal,
    Color? settingsTileGrey,
  }) {
    return Tokens(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      raised: raised ?? this.raised,
      thumb: thumb ?? this.thumb,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      radius: radius ?? this.radius,
      dark: dark ?? this.dark,
      zen: zen ?? this.zen,
      surfaceSolid: surfaceSolid ?? this.surfaceSolid,
      glassCard: glassCard ?? this.glassCard,
      glassFloat: glassFloat ?? this.glassFloat,
      edge: edge ?? this.edge,
      edgeFloat: edgeFloat ?? this.edgeFloat,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      accentText: accentText ?? this.accentText,
      accentTint: accentTint ?? this.accentTint,
      accentPressed: accentPressed ?? this.accentPressed,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      ambientGlow: ambientGlow ?? this.ambientGlow,
      heatmapEmpty: heatmapEmpty ?? this.heatmapEmpty,
      heatmap1: heatmap1 ?? this.heatmap1,
      heatmap2: heatmap2 ?? this.heatmap2,
      heatmap3: heatmap3 ?? this.heatmap3,
      heatmap4: heatmap4 ?? this.heatmap4,
      settingsTileBlue: settingsTileBlue ?? this.settingsTileBlue,
      settingsTileOrange: settingsTileOrange ?? this.settingsTileOrange,
      settingsTileRed: settingsTileRed ?? this.settingsTileRed,
      settingsTileGreen: settingsTileGreen ?? this.settingsTileGreen,
      settingsTileIndigo: settingsTileIndigo ?? this.settingsTileIndigo,
      settingsTileTeal: settingsTileTeal ?? this.settingsTileTeal,
      settingsTileGrey: settingsTileGrey ?? this.settingsTileGrey,
    );
  }

  @override
  Tokens lerp(Tokens? other, double t) {
    if (other == null) return this;
    return Tokens(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      thumb: Color.lerp(thumb, other.thumb, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      radius: uiLerpDouble(radius, other.radius, t)!,
      dark: t < .5 ? dark : other.dark,
      zen: t < .5 ? zen : other.zen,
      surfaceSolid: Color.lerp(surfaceSolid, other.surfaceSolid, t)!,
      glassCard: Color.lerp(glassCard, other.glassCard, t)!,
      glassFloat: Color.lerp(glassFloat, other.glassFloat, t)!,
      edge: Color.lerp(edge, other.edge, t)!,
      edgeFloat: Color.lerp(edgeFloat, other.edgeFloat, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      accentTint: Color.lerp(accentTint, other.accentTint, t)!,
      accentPressed: Color.lerp(accentPressed, other.accentPressed, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      ambientGlow: Color.lerp(ambientGlow, other.ambientGlow, t)!,
      heatmapEmpty: Color.lerp(heatmapEmpty, other.heatmapEmpty, t)!,
      heatmap1: Color.lerp(heatmap1, other.heatmap1, t)!,
      heatmap2: Color.lerp(heatmap2, other.heatmap2, t)!,
      heatmap3: Color.lerp(heatmap3, other.heatmap3, t)!,
      heatmap4: Color.lerp(heatmap4, other.heatmap4, t)!,
      settingsTileBlue: Color.lerp(settingsTileBlue, other.settingsTileBlue, t)!,
      settingsTileOrange: Color.lerp(settingsTileOrange, other.settingsTileOrange, t)!,
      settingsTileRed: Color.lerp(settingsTileRed, other.settingsTileRed, t)!,
      settingsTileGreen: Color.lerp(settingsTileGreen, other.settingsTileGreen, t)!,
      settingsTileIndigo: Color.lerp(settingsTileIndigo, other.settingsTileIndigo, t)!,
      settingsTileTeal: Color.lerp(settingsTileTeal, other.settingsTileTeal, t)!,
      settingsTileGrey: Color.lerp(settingsTileGrey, other.settingsTileGrey, t)!,
    );
  }
}

double? uiLerpDouble(double? a, double? b, double t) {
  if (a == null && b == null) return null;
  a ??= 0.0;
  b ??= 0.0;
  return a + (b - a) * t;
}

TextStyle mono(BuildContext context, {double size = 10.5, Color? color, FontWeight weight = FontWeight.w500, double spacing = 1.2}) {
  final t = Tokens.of(context);
  return monoFont(fontSize: size, color: color ?? t.muted, fontWeight: weight, letterSpacing: spacing);
}

/// Legacy monoFont wrapper returning tabular Inter.
TextStyle monoFont({double? fontSize, Color? color, FontWeight? fontWeight, double? letterSpacing, double? height}) {
  return GoogleFonts.inter(
    fontSize: fontSize,
    color: color,
    fontWeight: fontWeight,
    letterSpacing: (letterSpacing ?? 0) > .5 ? .1 : letterSpacing,
    height: height,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// Zen font is always Inter.
String zenFont(Settings s) => 'Inter';

ThemeData buildTheme(Brightness b, Settings s) {
  const dark = true;
  const accent = Color(0xFF2D6BFF);
  const onAccent = Colors.white;

  const t = Tokens(
    bg: Color(0xFF000000),
    surface: Color(0xFF121212),
    raised: Color(0xFF1C1C1E),
    thumb: Color(0xFF3A3A3C),
    ink: Color(0xFFF5F5F7),
    muted: Color(0x9EFFFFFF),
    line: Color(0x1AFFFFFF),
    accent: accent,
    onAccent: onAccent,
    radius: 20,
    dark: dark,
    zen: true,
  );

  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  final text = GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: t.textPrimary, displayColor: t.textPrimary);
  final field = OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none);

  return base.copyWith(
    extensions: [t],
    scaffoldBackgroundColor: t.bg,
    canvasColor: t.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark).copyWith(
      primary: accent,
      onPrimary: onAccent,
      surface: t.surface,
      onSurface: t.textPrimary,
      outline: t.edge,
    ),
    textTheme: text,
    splashFactory: InkSparkle.splashFactory,
    highlightColor: t.textPrimary.withValues(alpha: .04),
    dividerTheme: DividerThemeData(color: t.edge, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: t.bg,
      foregroundColor: t.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: const Color(0xFF000000),
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      titleTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surfaceSolid,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surfaceSolid,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: t.surfaceSolid,
      contentTextStyle: monoFont(color: t.textPrimary, fontSize: 13),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: t.surfaceSolid,
      hintStyle: TextStyle(color: t.textTertiary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: field,
      enabledBorder: field,
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: accent, width: 1.5)),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 4,
      activeTrackColor: accent,
      inactiveTrackColor: const Color(0x1FFFFFFF),
      thumbColor: Colors.white,
      overlayShape: SliderComponentShape.noOverlay,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10, elevation: 1),
      tickMarkShape: SliderTickMarkShape.noTickMark,
      showValueIndicator: ShowValueIndicator.never,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: t.surfaceSolid,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    textSelectionTheme: TextSelectionThemeData(
      selectionColor: accent.withValues(alpha: .35),
      selectionHandleColor: accent,
      cursorColor: accent,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: accent, linearTrackColor: const Color(0x14FFFFFF), borderRadius: BorderRadius.circular(3)),
  );
}
