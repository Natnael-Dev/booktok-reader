import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'settings.dart';

/// Motion and animation tokens for BookTok.
class AppMotion {
  const AppMotion._();

  // Durations
  static const Duration press = Duration(milliseconds: 120);
  static const Duration small = Duration(milliseconds: 200);
  static const Duration sheetSpring = Duration(milliseconds: 320);
  static const Duration hero = Duration(milliseconds: 450);
  static const Duration ringFill = Duration(milliseconds: 600);
  static const Duration toast = Duration(milliseconds: 2000);

  // Press Scale
  static const double pressScale = 0.97;

  // Curves
  static const Curve easeOut = Curves.easeOut;
  static const Curve easeOutCubic = Curves.easeOutCubic;

  /// Spring description (stiffness 300, damping 30, mass 1).
  static const SpringDescription spring = SpringDescription(
    mass: 1.0,
    stiffness: 300.0,
    damping: 30.0,
  );

  /// Helper to check whether animations should be reduced or disabled.
  static bool reduceMotion(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  /// Trigger light haptic feedback (nav switch, toggle, chip, bookmark).
  static void hapticLight() {
    if (Settings.i.haptics) {
      HapticFeedback.lightImpact();
    }
  }

  /// Trigger medium haptic feedback (goal reached, confirm dialog).
  static void hapticMedium() {
    if (Settings.i.haptics) {
      HapticFeedback.mediumImpact();
    }
  }
}
