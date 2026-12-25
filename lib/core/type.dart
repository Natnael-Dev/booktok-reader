import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography scale for BookTok based on Inter (UI) and Literata (Reading).
class AppType {
  const AppType._();

  /// 34 / 40, 800 (ExtraBold), tracking -0.4. Large screen titles (Library, Stats, etc.)
  /// Uses bundled Inter family directly so w800 resolves cleanly without runtime font fetch.
  static TextStyle display({Color? color}) => TextStyle(
        fontFamily: 'Inter',
        fontSize: 34,
        height: 40 / 34,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: color,
      );

  /// 28 / 34, 700. Detail screen titles
  static TextStyle title1({Color? color}) => GoogleFonts.inter(
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w700,
        color: color,
      );

  /// 22 / 28, 700. Section headers, sheet titles
  static TextStyle title2({Color? color}) => GoogleFonts.inter(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w700,
        color: color,
      );

  /// 17 / 22, 600. Compact headers, button labels
  static TextStyle headline({Color? color}) => GoogleFonts.inter(
        fontSize: 17,
        height: 22 / 17,
        fontWeight: FontWeight.w600,
        color: color,
      );

  /// 16 / 24, 400. Descriptions, notes
  static TextStyle body({Color? color}) => GoogleFonts.inter(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: color,
      );

  /// 15 / 22, 400. Secondary text
  static TextStyle callout({Color? color}) => GoogleFonts.inter(
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        color: color,
      );

  /// 13 / 18, 500. Metadata, subtitles
  static TextStyle subhead({Color? color}) => GoogleFonts.inter(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        color: color,
      );

  /// 12 / 16, 400. Footnotes, captions
  static TextStyle footnote({Color? color}) => GoogleFonts.inter(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
        color: color,
      );

  /// 12 / 16, 500. Tiny labels
  static TextStyle caption({Color? color}) => GoogleFonts.inter(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: color,
      );

  /// 11 / 14, 500. Navigation pill labels
  static TextStyle navLabel({Color? color}) => GoogleFonts.inter(
        fontSize: 11,
        height: 14 / 11,
        fontWeight: FontWeight.w500,
        color: color,
      );

  /// Tabular numbers for dashboard, timers, and statistics.
  static TextStyle tabular({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color,
      );

  /// Reading serif font (Literata).
  static TextStyle reading({
    double fontSize = 18,
    double height = 1.6,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
  }) =>
      GoogleFonts.literata(
        fontSize: fontSize,
        height: height,
        fontWeight: fontWeight,
        color: color,
      );
}
