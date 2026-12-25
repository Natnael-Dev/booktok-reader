import 'dart:ui';
import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Global policy controlling backdrop blur performance and budget.
class GlassPolicy {
  GlassPolicy._();

  /// Whether live backdrop blurs are enabled (defaults to true).
  /// Falls back to solid dark surface when disabled on low-power devices.
  static bool blurEnabled = true;

  /// Counter of active live blurs currently attached to the widget tree.
  static int _activeBlurs = 0;

  /// Maximum allowed live blurs per screen (budget: 3).
  static const int maxLiveBlurs = 3;

  /// Whether a new blur can be registered within the budget.
  static bool get canBlur => blurEnabled && _activeBlurs < maxLiveBlurs;

  static void registerBlur() {
    _activeBlurs++;
  }

  static void unregisterBlur() {
    if (_activeBlurs > 0) _activeBlurs--;
  }
}

/// GlassCard: lightweight surface without expensive live blur.
/// Uses #121212 (surface) fill without border outline.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.radius = 20.0,
    this.padding = const EdgeInsets.all(16.0),
    this.margin,
    this.color,
    this.border,
    this.onTap,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final BoxBorder? border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final borderRad = BorderRadius.circular(radius);

    Widget content = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? t.surface,
        borderRadius: borderRad,
        border: border,
      ),
      child: ClipRRect(
        borderRadius: borderRad,
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );

    if (onTap != null) {
      content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: content,
      );
    }

    return content;
  }
}

/// GlassFloat: premium floating glass container with real BackdropFilter.
/// Features sigma 24 blur, 60% dark fill, 12% white highlight border,
/// and soft black drop shadow (0/8/32 @ 50%).
class GlassFloat extends StatefulWidget {
  const GlassFloat({
    super.key,
    required this.child,
    this.radius = 32.0,
    this.padding,
    this.margin,
    this.sigma = 24.0,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double sigma;

  @override
  State<GlassFloat> createState() => _GlassFloatState();
}

class _GlassFloatState extends State<GlassFloat> {
  bool _registered = false;

  @override
  void initState() {
    super.initState();
    if (GlassPolicy.canBlur) {
      GlassPolicy.registerBlur();
      _registered = true;
    }
  }

  @override
  void dispose() {
    if (_registered) {
      GlassPolicy.unregisterBlur();
      _registered = false;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final borderRad = BorderRadius.circular(widget.radius);
    final shouldBlur = _registered && GlassPolicy.blurEnabled;

    Widget inner = Container(
      padding: widget.padding,
      decoration: BoxDecoration(
        color: shouldBlur ? t.glassFloat : t.surfaceSolid.withValues(alpha: 0.92),
        borderRadius: borderRad,
        border: Border.all(
          color: const Color(0x1FFFFFFF), // 12% white edge
          width: 1.0,
        ),
      ),
      child: widget.child,
    );

    if (shouldBlur) {
      inner = ClipRRect(
        borderRadius: borderRad,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: widget.sigma, sigmaY: widget.sigma),
          child: inner,
        ),
      );
    } else {
      inner = ClipRRect(
        borderRadius: borderRad,
        child: inner,
      );
    }

    return Container(
      margin: widget.margin,
      decoration: BoxDecoration(
        borderRadius: borderRad,
        boxShadow: const [
          BoxShadow(
            color: Color(0x80000000), // 50% black
            offset: Offset(0, 8),
            blurRadius: 32,
            spreadRadius: 0,
          ),
        ],
      ),
      child: inner,
    );
  }
}

/// AmbientGlow: soft radial brand glow for top-level headers / backgrounds.
class AmbientGlow extends StatelessWidget {
  const AmbientGlow({
    super.key,
    this.size = 300.0,
    this.color = const Color(0x332D6BFF), // 20% accent
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}
