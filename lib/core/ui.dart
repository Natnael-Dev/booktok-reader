import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/book.dart';
import 'settings.dart';
import 'theme.dart';
import 'glass.dart';
import 'icons.dart';
import 'motion.dart';
import 'type.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../widgets/collection_palette.dart';

/// Greys out [child] (cover art) when the monochrome theme is on.
Widget monoImage(Widget child) {
  if (!Settings.i.mono) return child;
  return ColorFiltered(
    colorFilter: const ColorFilter.matrix([.2126, .7152, .0722, 0, 0, .2126, .7152, .0722, 0, 0, .2126, .7152, .0722, 0, 0, 0, 0, 0, 1, 0]),
    child: child,
  );
}

void haptic([bool heavy = false]) {
  if (!Settings.i.haptics) return;
  heavy ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
}

void toast(BuildContext context, String msg) {
  ToastX.show(context, msg);
}

/// Uppercase monospace label: the voice of the interface.
class Label extends StatelessWidget {
  const Label(this.text, {super.key, this.color, this.size = 10.5, this.weight = FontWeight.w500});

  final String text;
  final Color? color;
  final double size;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    // Zen: sentence case in the regular face.
    final zen = Tokens.of(context).zen;
    return Text(zen ? _sentence(text) : text.toUpperCase(), style: mono(context, size: size, color: color, weight: weight), maxLines: 1, overflow: TextOverflow.ellipsis);
  }

  /// 'NO RESULTS' becomes 'No results'; single all-caps words (EPUB, PDF) stay as they are.
  static String _sentence(String s) => !s.contains(' ') || s != s.toUpperCase() ? s : s[0] + s.substring(1).toLowerCase();
}

/// A page's technical kicker line ("SYSTEM / CONFIGURATION"). Zen has no use for it.
class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key, this.pip = 8});
  final String text;
  final double pip;

  @override
  Widget build(BuildContext context) {
    if (Tokens.of(context).zen) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [Pip(size: pip), Flexible(child: Label(text, size: 9.5))]));
  }
}

/// A screen's app-bar title: a tiny mono label, or in zen a normal readable title.
class AppTitle extends StatelessWidget {
  const AppTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    if (t.zen) return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.ink, fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -.2));
    return Label(text, color: t.ink);
  }
}

/// All caps in the industrial look, as written in zen.
String caps(String s) => Settings.i.zen ? s : s.toUpperCase();

/// The small accent square that marks a page's kicker line (hidden in zen).
class Pip extends StatelessWidget {
  const Pip({super.key, this.size = 8});
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    if (t.zen) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(right: 8), child: Container(width: size, height: size, color: t.accent));
  }
}

/// "01 — LIBRARY ............ trailing"
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.index, this.title, {super.key, this.trailing, this.padding = const EdgeInsets.fromLTRB(20, 24, 20, 10)});

  final String index;
  final String title;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    if (t.zen) {
      return Padding(
        padding: padding.copyWith(top: padding.top + 4),
        child: Row(children: [
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.ink, fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -.2))),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ]),
      );
    }
    return Padding(
      padding: padding,
      child: Row(children: [
        if (index.isNotEmpty) ...[Label(index, color: t.accent, weight: FontWeight.w700), const SizedBox(width: 10)],
        Label(title, color: t.ink, weight: FontWeight.w600),
        const SizedBox(width: 10),
        Expanded(child: Container(height: 1, color: t.line)),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!],
      ]),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.onTap, this.border});

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final box = Container(
      padding: padding,
      decoration: t.zen
          ? BoxDecoration(
              color: color ?? t.surface,
              borderRadius: t.br,
              border: border == null ? null : Border.all(color: border!),
              boxShadow: t.dark ? null : [BoxShadow(color: Colors.black.withValues(alpha: .04), blurRadius: 16, offset: const Offset(0, 4))],
            )
          : BoxDecoration(color: color ?? t.surface, borderRadius: t.br, border: Border.all(color: border ?? t.line)),
      child: child,
    );
    if (onTap == null) return box;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {
      haptic();
      onTap!();
    }, child: box);
  }
}

/// Square, hairline-bordered tool button.
class ToolButton extends StatefulWidget {
  const ToolButton(this.icon, {super.key, this.onTap, this.label, this.active = false, this.size = 44, this.tooltip, this.color, this.onLongPress});

  final IconData icon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? label;
  final bool active;
  final double size;
  final String? tooltip;
  final Color? color;

  @override
  State<ToolButton> createState() => _ToolButtonState();
}

class _ToolButtonState extends State<ToolButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final disabled = widget.onTap == null && widget.onLongPress == null;
    final reduceMotion = AppMotion.reduceMotion(context);
    final fg = widget.active ? t.onAccent : (widget.color ?? t.ink);
    final targetSize = math.max(widget.size, 44.0);
    final bgZen = widget.active
        ? (_pressed ? t.accentPressed : t.accent)
        : (_pressed ? t.thumb : t.raised);
    final bgLegacy = widget.active
        ? (_pressed ? t.accentPressed : t.accent)
        : (_pressed ? t.thumb : t.raised.withValues(alpha: t.dark ? 1 : .7));

    Widget w = Opacity(
      opacity: disabled ? 0.4 : 1.0,
      child: Semantics(
        container: true,
        button: true,
        enabled: !disabled,
        label: widget.tooltip ?? widget.label,
        child: Listener(
          onPointerDown: disabled ? null : (_) => _setPressed(true),
          onPointerUp: disabled ? null : (_) => _setPressed(false),
          onPointerCancel: disabled ? null : (_) => _setPressed(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapCancel: disabled ? null : () => _setPressed(false),
            onTap: widget.onTap == null
                ? null
                : () {
                    haptic();
                    widget.onTap!();
                  },
            onLongPress: widget.onLongPress,
            child: ExcludeSemantics(
              child: AnimatedScale(
                scale: (!disabled && _pressed) ? AppMotion.pressScale : 1.0,
                duration: reduceMotion ? Duration.zero : AppMotion.press,
                curve: AppMotion.easeOut,
                child: AnimatedContainer(
                  duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 160),
                  height: targetSize,
                  constraints: BoxConstraints(minWidth: targetSize, minHeight: 44.0),
                  padding: EdgeInsets.symmetric(horizontal: widget.label == null ? 0 : 12),
                  decoration: t.zen
                      ? BoxDecoration(color: bgZen, borderRadius: BorderRadius.circular(12))
                      : BoxDecoration(
                          color: bgLegacy,
                          borderRadius: t.br,
                          border: Border.all(color: widget.active ? t.accent : t.line),
                        ),
                  child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(widget.icon, size: 19, color: fg),
                    if (widget.label != null) ...[
                      const SizedBox(width: 8),
                      Flexible(child: Label(widget.label!, color: fg, weight: FontWeight.w600)),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (widget.tooltip != null) w = Tooltip(message: widget.tooltip!, child: w);
    return w;
  }
}

class PrimaryButton extends StatefulWidget {
  const PrimaryButton(
    this.label, {
    super.key,
    this.onTap,
    this.icon,
    this.expand = false,
    this.ghost = false,
    this.loading = false,
  }) : onPressed = null;

  const PrimaryButton.named({
    super.key,
    required this.label,
    VoidCallback? onPressed,
    VoidCallback? onTap,
    this.icon,
    this.expand = false,
    this.ghost = false,
    this.loading = false,
  })  : onTap = onTap ?? onPressed,
        onPressed = onPressed ?? onTap;

  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;
  final bool ghost;
  final bool loading;

  VoidCallback? get _callback => onTap ?? onPressed;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final cb = widget._callback;
    final disabled = cb == null || widget.loading;
    final reduceMotion = AppMotion.reduceMotion(context);
    final fg = widget.ghost ? (t.zen ? t.textPrimary : t.ink) : t.onAccent;
    final bg = widget.ghost
        ? (t.zen ? (_pressed ? t.thumb : t.raised) : Colors.transparent)
        : (_pressed ? t.accentPressed : t.accent);

    return Opacity(
      opacity: disabled ? 0.4 : 1.0,
      child: Semantics(
        container: true,
        button: true,
        enabled: !disabled,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: disabled ? null : (_) => _setPressed(true),
          onTapUp: disabled ? null : (_) => _setPressed(false),
          onTapCancel: disabled ? null : () => _setPressed(false),
          onTap: disabled
              ? null
              : () {
                  if (t.zen) {
                    AppMotion.hapticLight();
                  } else {
                    haptic(true);
                  }
                  cb();
                },
          child: ExcludeSemantics(
            child: AnimatedScale(
              scale: (!disabled && _pressed) ? AppMotion.pressScale : 1.0,
              duration: reduceMotion ? Duration.zero : AppMotion.press,
              curve: AppMotion.easeOut,
              child: Container(
                constraints: BoxConstraints(
                  minHeight: t.zen ? 50.0 : 48.0,
                  minWidth: 44.0,
                ),
                width: widget.expand ? double.infinity : null,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: t.zen
                    ? BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(25),
                      )
                    : BoxDecoration(
                        color: bg,
                        borderRadius: t.br,
                        border: Border.all(color: widget.ghost ? t.ink : t.accent),
                      ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.loading) ...[
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(fg),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ] else if (widget.icon != null) ...[
                      Icon(widget.icon, size: 20, color: fg),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        t.zen ? widget.label : widget.label.toUpperCase(),
                        textAlign: TextAlign.center,
                        softWrap: true,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.zen
                            ? AppType.headline(color: fg)
                            : monoFont(fontSize: 11.5, color: fg, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Segmented hardware switch.
class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.values, required this.labels, required this.value, required this.onChanged});

  final List<T> values;
  final List<String> labels;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedX<T>(
        values: values,
        labels: labels,
        value: value,
        onChanged: onChanged,
      );
}

/// A labelled slider with a numeric read-out.
class SliderRow extends StatelessWidget {
  const SliderRow({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.format,
    this.icon,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String Function(double)? format;
  final ValueChanged<double> onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        if (icon != null) ...[Icon(icon, size: 16, color: t.muted), const SizedBox(width: 8)],
        SizedBox(width: 96, child: Label(label)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: (v) {
              if (divisions != null) haptic();
              onChanged(v);
            },
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 54,
          padding: const EdgeInsets.symmetric(vertical: 4),
          alignment: Alignment.center,
          decoration: t.zen ? null : BoxDecoration(color: t.bg, border: Border.all(color: t.line), borderRadius: t.br),
          child: Text(format?.call(value) ?? value.toStringAsFixed(1), style: mono(context, size: 11, color: t.ink, spacing: 0)),
        ),
      ]),
    );
  }
}

/// Rectangular toggle switch.
class Toggle extends StatelessWidget {
  const Toggle({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => ToggleX(value: value, onChanged: onChanged);
}

class ToggleRow extends StatelessWidget {
  const ToggleRow({super.key, required this.label, required this.value, required this.onChanged, this.hint});

  final String label;
  final String? hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: t.ink, fontSize: 14.5, fontWeight: FontWeight.w500)),
            if (hint != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(hint!, style: TextStyle(color: t.muted, fontSize: 12.5))),
          ]),
        ),
        const SizedBox(width: 12),
        Toggle(value: value, onChanged: onChanged),
      ]),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color, this.filled = false, this.onTap});

  final String text;
  final Color? color;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = color ?? t.ink;
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              haptic();
              onTap!();
            },
      // Center with factors of 1 hugs the chip, and centres it when a horizontal
      // list forces its children to the full row height.
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.symmetric(horizontal: t.zen ? 12 : 10, vertical: t.zen ? 7 : 6),
        decoration: t.zen
            ? BoxDecoration(color: filled ? c : t.raised, borderRadius: BorderRadius.circular(9))
            : BoxDecoration(
                color: filled ? c : Colors.transparent,
                borderRadius: t.br,
                border: Border.all(color: filled ? c : t.line),
              ),
        child: Label(text, color: filled ? (c.computeLuminance() > .5 ? Colors.black : Colors.white) : c, weight: FontWeight.w600),
        ),
      ),
    );
  }
}

Future<T?> showSheet<T>(BuildContext context, {required Widget Function(BuildContext) builder, bool scroll = true, double maxHeight = .88}) {
  final t = Tokens.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: t.raised,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    // A min width as well, or a sheet with short content shrinks to fit it.
    constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width, maxHeight: MediaQuery.of(context).size.height * maxHeight),
    builder: (ctx) {
      final bottomInset = math.max(MediaQuery.viewPaddingOf(ctx).bottom, MediaQuery.viewInsetsOf(ctx).bottom);
      return Padding(
        key: const Key('sheet_padding'),
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          Container(
            key: const Key('sheet_drag_handle'),
            width: 36,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
          const SizedBox(height: 8),
          Flexible(child: scroll ? SingleChildScrollView(child: builder(ctx)) : builder(ctx)),
        ]),
      );
    },
  );
}

Future<String?> promptText(BuildContext context, {required String title, String initial = '', String hint = ''}) =>
    PromptX.show(context, title: title, initial: initial, hint: hint);

Future<bool> confirm(BuildContext context, String title, String body) =>
    ConfirmX.show(context, title: title, message: body, destructive: true);

/// A book cover: the real one if we have it, otherwise a generated
/// "spec sheet" cover in the industrial style.
class Cover extends StatelessWidget {
  const Cover(
    this.book, {
    super.key,
    this.width,
    this.showProgress = false,
    this.progressPercentage,
    this.isFinished,
  });

  final Book book;
  final double? width;
  final bool showProgress;
  final double? progressPercentage;
  final bool? isFinished;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final path = book.coverPath;
    final hasFile = path != null && File(path).existsSync();
    final finished = isFinished ?? (book.status == ReadStatus.finished);
    final prog = (progressPercentage ?? book.progress).clamp(0.0, 1.0);

    return AspectRatio(
      aspectRatio: 2 / 3,
      child: Container(
        width: width,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: t.edge),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: t.dark ? .5 : .1),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            monoImage(hasFile
                ? Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => GeneratedCover(book),
                  )
                : GeneratedCover(book)),
            if (!t.zen)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 6,
                child: Container(color: Colors.black.withValues(alpha: .12)),
              ),
            if (finished)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: t.accent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(AppIcons.check, size: 12, color: Colors.white),
                ),
              ),
            if (showProgress && prog > 0 && !finished) ...[
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 3,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: prog,
                  child: Container(color: t.accent),
                ),
              ),
              Positioned(
                right: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${(prog * 100).toInt()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class GeneratedCover extends StatelessWidget {
  const GeneratedCover(this.book, {super.key});
  final Book book;

  static const _palette = [
    Color(0xFF1D1D1B), Color(0xFFD9D6CE), Color(0xFFFF5A1F), Color(0xFF2D6BFF), //
    Color(0xFF3A4A3F), Color(0xFFB8B2A3), Color(0xFF8C2F1E), Color(0xFFFFC300),
  ];

  /// Soft, calm low-saturation tones for zen covers.
  static const _zenPalette = [
    Color(0xFF1A2238), // Deep Navy
    Color(0xFF1C2D27), // Slate Forest
    Color(0xFF291D2B), // Charcoal Plum
    Color(0xFF2C211B), // Warm Espresso
    Color(0xFF202226), // Graphite Iron
    Color(0xFF22281D), // Deep Olive
  ];

  @override
  Widget build(BuildContext context) {
    final h = book.title.hashCode.abs();
    if (Tokens.of(context).zen) {
      final bg = _zenPalette[h % _zenPalette.length];
      final fg = bg.computeLuminance() > .45 ? const Color(0xFF26262B) : const Color(0xFFF4F4F5);
      return Container(
        color: bg,
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(builder: (context, c) {
          final scale = (c.maxWidth / 120).clamp(.6, 2.0);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  book.title,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 14 * scale,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Literata',
                  ),
                ),
              ),
              if (book.author.isNotEmpty && c.maxHeight > 60 * scale) ...[
                SizedBox(height: 4 * scale),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg.withValues(alpha: .7),
                    fontSize: 9.5 * scale,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ],
          );
        }),
      );
    }
    final bg = _palette[h % _palette.length];
    final fg = bg.computeLuminance() > .45 ? const Color(0xFF151515) : const Color(0xFFF2F0EA);
    return Container(
      color: bg,
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
      child: LayoutBuilder(builder: (context, c) {
        final scale = (c.maxWidth / 120).clamp(.6, 2.0);
        // Thumbnails and square audio art don't have the room for everything:
        // the title stays, and the rest goes as the space runs out.
        final short = c.maxHeight < 100 * scale;
        final tiny = c.maxHeight < 60 * scale;
        return ClipRect(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!short) ...[
              Row(children: [
                Expanded(child: Text(book.formatLabel, maxLines: 1, overflow: TextOverflow.clip, softWrap: false, style: monoFont(color: fg.withValues(alpha: .7), fontSize: 8 * scale, letterSpacing: 1))),
                Text('№${(h % 999).toString().padLeft(3, '0')}', style: monoFont(color: fg.withValues(alpha: .7), fontSize: 8 * scale)),
              ]),
              SizedBox(height: 6 * scale),
              Container(height: 1, color: fg.withValues(alpha: .4)),
            ],
            Expanded(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  book.title,
                  maxLines: tiny ? 3 : 4,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceGrotesk(color: fg, fontSize: 15 * scale, height: 1.05, fontWeight: FontWeight.w700, letterSpacing: -.3),
                ),
              ),
            ),
            if (!tiny && book.author.isNotEmpty) ...[
              SizedBox(height: 6 * scale),
              Text(book.author.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: monoFont(color: fg.withValues(alpha: .75), fontSize: 7.5 * scale, letterSpacing: .8)),
            ],
            if (!short) ...[
              SizedBox(height: 8 * scale),
              // barcode strip, clipped to whatever width the cover has
              SizedBox(
                height: 10 * scale,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    maxWidth: double.infinity,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < 22; i++)
                        Container(width: ((h >> (i % 16)) & 1) == 1 ? 2 : 1, margin: const EdgeInsets.only(right: 1.5), color: fg.withValues(alpha: .7)),
                    ]),
                  ),
                ),
              ),
            ],
          ]),
        );
      }),
    );
  }
}

String fmtDuration(int seconds, {bool short = false}) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (h > 0) return short ? '${h}h${m.toString().padLeft(2, '0')}' : '${h}h ${m}m';
  if (m > 0) return '${m}m';
  return '${seconds}s';
}

const approvedHighlightColors = <Color>[
  Color(0xFFFFD60A), // 0: Yellow
  Color(0xFF30D158), // 1: Green
  Color(0xFF64A8FF), // 2: Blue
  Color(0xFFFF6FA8), // 3: Pink
  Color(0xFFBF8CFF), // 4: Purple
];

Color highlightColor(int index) {
  return switch (index) {
    0 => approvedHighlightColors[0], // Yellow
    1 => approvedHighlightColors[0], // Legacy Orange safely remapped to Yellow (no orange)
    2 => approvedHighlightColors[1], // Legacy Green -> New Green
    3 => approvedHighlightColors[2], // Legacy Blue -> New Blue
    4 => approvedHighlightColors[4], // Legacy Purple -> New Purple
    5 => approvedHighlightColors[3], // Legacy Pink -> New Pink
    6 => approvedHighlightColors[2], // Legacy Cyan -> New Blue
    _ => approvedHighlightColors[index.abs() % approvedHighlightColors.length],
  };
}

Color mapLegacyHighlightColor(int storedIndex) => highlightColor(storedIndex);

class TypePreset {
  const TypePreset(this.name, {required this.fontSize, required this.lineHeight, required this.letterSpacing});
  final String name;
  final double fontSize;
  final double lineHeight;
  final double letterSpacing;

  static const compact = TypePreset('Compact', fontSize: 16, lineHeight: 1.4, letterSpacing: -0.2);
  static const comfortable = TypePreset('Comfortable', fontSize: 18, lineHeight: 1.6, letterSpacing: 0.0);
  static const relaxed = TypePreset('Relaxed', fontSize: 20, lineHeight: 1.8, letterSpacing: 0.2);

  static const all = [compact, comfortable, relaxed];
}

String pad(int n, [int w = 2]) => n.toString().padLeft(w, '0');

/// Long text that starts clipped to [lines], with a Read more / Collapse switch.
class CollapsibleText extends StatefulWidget {
  const CollapsibleText(this.text, {super.key, this.style, this.lines = 6});

  final String text;
  final TextStyle? style;
  final int lines;

  @override
  State<CollapsibleText> createState() => _CollapsibleTextState();
}

class _CollapsibleTextState extends State<CollapsibleText> {
  bool _open = false;

  void _toggle() {
    haptic();
    setState(() => _open = !_open);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    return LayoutBuilder(builder: (context, c) {
      final painter = TextPainter(
        text: TextSpan(text: widget.text, style: style),
        maxLines: widget.lines,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: c.maxWidth);
      final long = painter.didExceedMaxLines;
      painter.dispose();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // The text itself is a toggle too, not just the button under it.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: long ? _toggle : null,
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Text(widget.text, style: style, maxLines: _open || !long ? null : widget.lines, overflow: _open || !long ? null : TextOverflow.fade),
          ),
        ),
        if (long)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Label(_open ? 'Collapse' : 'Read more', color: t.accent, weight: FontWeight.w600),
                const SizedBox(width: 4),
                Icon(_open ? Icons.keyboard_arrow_up_sharp : Icons.keyboard_arrow_down_sharp, size: 16, color: t.accent),
              ]),
            ),
          ),
      ]);
    });
  }
}

/// 1 to 5, tap the current value to clear.
class RatingBar extends StatelessWidget {
  const RatingBar({
    super.key,
    required this.value,
    this.onChanged,
    this.size = 18,
    this.readOnly = false,
  });

  final int value;
  final ValueChanged<int>? onChanged;
  final double size;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: readOnly || onChanged == null
                ? null
                : () {
                    haptic();
                    onChanged!(value == i ? 0 : i);
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Icon(
                LucideIcons.star,
                size: size,
                color: i <= value ? CollectionPalette.starGold : t.textTertiary.withValues(alpha: 0.35),
              ),
            ),
          ),
      ],
    );
  }
}

/// A setting with room to read it: a title, what it does, a big value,
/// and a slider with exact +/- steps.
class SettingSlider extends StatelessWidget {
  const SettingSlider({super.key, required this.title, this.hint, required this.value, required this.min, required this.max, required this.onChanged, this.step = 1, this.unit = ''});

  final String title;
  final String? hint;
  final int value;
  final int min;
  final int max;
  final int step;
  final String unit;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    void go(int v) => onChanged(v.clamp(min, max));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600)),
                if (hint != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(hint!, style: TextStyle(color: t.muted, fontSize: 13.5, height: 1.3))),
              ]),
            ),
            const SizedBox(width: 12),
            Text('$value', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: t.accent, height: 1)),
            if (unit.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 4, top: 10), child: Text(unit, style: TextStyle(color: t.muted, fontSize: 13))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            ToolButton(
              Icons.remove_sharp,
              size: 40,
              tooltip: 'Decrease $title',
              onTap: value <= min ? null : () => go(value - step),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Slider(
                value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: (max - min) ~/ step,
                onChanged: (v) {
                  haptic();
                  go(v.round());
                },
              ),
            ),
            const SizedBox(width: 10),
            ToolButton(
              Icons.add_sharp,
              size: 40,
              tooltip: 'Increase $title',
              onTap: value >= max ? null : () => go(value + step),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// An on/off setting with room to read it.
class SettingToggle extends StatelessWidget {
  const SettingToggle({super.key, required this.title, this.hint, required this.value, required this.onChanged});
  final String title;
  final String? hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        onTap: () => onChanged(!value),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600)),
              if (hint != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(hint!, style: TextStyle(color: t.muted, fontSize: 13.5, height: 1.3))),
            ]),
          ),
          const SizedBox(width: 12),
          Toggle(value: value, onChanged: onChanged),
        ]),
      ),
    );
  }
}


// ---------------- Zen Shared Components ----------------

enum ToastType { info, success, error }

class ToastX {
  ToastX._();
  static void show(BuildContext context, String message, {ToastType type = ToastType.info}) {
    final t = Tokens.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        duration: AppMotion.toast,
        content: GlassFloat(
          radius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (type == ToastType.success)
                Icon(AppIcons.check, size: 18, color: t.success)
              else if (type == ToastType.error)
                Icon(AppIcons.close, size: 18, color: t.error)
              else
                Icon(AppIcons.sparkles, size: 18, color: t.accentText),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  message,
                  style: AppType.callout(color: t.textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ConfirmX {
  ConfirmX._();
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) async {
    final t = Tokens.of(context);
    final res = await showSheet<bool>(context, builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: AppType.title2(color: t.textPrimary)),
        const SizedBox(height: 12),
        Text(message, style: AppType.body(color: t.textSecondary)),
        const SizedBox(height: 20),
        if (destructive)
          TextButton(onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel, style: AppType.headline(color: t.error)))
        else
          PrimaryButton(confirmLabel, onTap: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 8),
        SecondaryButton(label: cancelLabel, onPressed: () => Navigator.pop(ctx, false)),
      ]),
    ));
    return res ?? false;
  }
}

class PromptX {
  PromptX._();
  static Future<String?> show(BuildContext context, {
    required String title, String initial = '', String hint = '',
  }) => showSheet<String>(context, builder: (_) => _PromptContent(title: title, initial: initial, hint: hint));
}

class _PromptContent extends StatefulWidget {
  const _PromptContent({required this.title, required this.initial, required this.hint});
  final String title, initial, hint;
  @override
  State<_PromptContent> createState() => _PromptContentState();
}

class _PromptContentState extends State<_PromptContent> {
  late final _controller = TextEditingController(text: widget.initial);
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), child: Column(
      mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(widget.title, style: AppType.title2(color: t.textPrimary)),
      const SizedBox(height: 16),
      TextField(controller: _controller, autofocus: true, textInputAction: TextInputAction.done,
        decoration: InputDecoration(hintText: widget.hint, filled: true, fillColor: t.surface),
        onSubmitted: (value) => Navigator.pop(context, value)),
      const SizedBox(height: 20),
      PrimaryButton('OK', onTap: () => Navigator.pop(context, _controller.text)),
      const SizedBox(height: 8),
      SecondaryButton(label: 'Cancel', onPressed: () => Navigator.pop(context)),
    ]));
  }
}

class SecondaryButton extends StatefulWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 48.0,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  State<SecondaryButton> createState() => _SecondaryButtonState();
}

class _SecondaryButtonState extends State<SecondaryButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final disabled = widget.onPressed == null;
    final reduceMotion = AppMotion.reduceMotion(context);
    return Opacity(
      opacity: disabled ? 0.4 : 1.0,
      child: Semantics(
        container: true,
        button: true,
        enabled: !disabled,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: disabled ? null : (_) => _setPressed(true),
          onTapUp: disabled ? null : (_) => _setPressed(false),
          onTapCancel: disabled ? null : () => _setPressed(false),
          onTap: disabled
              ? null
              : () {
                  AppMotion.hapticLight();
                  widget.onPressed!();
                },
          child: ExcludeSemantics(
            child: AnimatedScale(
              scale: (!disabled && _pressed) ? AppMotion.pressScale : 1.0,
              duration: reduceMotion ? Duration.zero : AppMotion.press,
              curve: AppMotion.easeOut,
              child: Container(
                constraints: BoxConstraints(
                  minHeight: math.max(44.0, widget.height),
                  minWidth: 44.0,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: _pressed ? t.thumb : t.raised,
                  borderRadius: BorderRadius.circular(math.max(44.0, widget.height) / 2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, size: 20, color: t.textPrimary),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        softWrap: true,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.headline(color: t.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TextButtonX extends StatefulWidget {
  const TextButtonX({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final IconData? icon;

  @override
  State<TextButtonX> createState() => _TextButtonXState();
}

class _TextButtonXState extends State<TextButtonX> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final disabled = widget.onPressed == null;
    final reduceMotion = AppMotion.reduceMotion(context);
    final textColor = widget.color ?? t.accentText;
    return Opacity(
      opacity: disabled ? 0.4 : (_pressed ? 0.7 : 1.0),
      child: Semantics(
        container: true,
        button: true,
        enabled: !disabled,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: disabled ? null : (_) => _setPressed(true),
          onTapUp: disabled ? null : (_) => _setPressed(false),
          onTapCancel: disabled ? null : () => _setPressed(false),
          onTap: disabled
              ? null
              : () {
                  AppMotion.hapticLight();
                  widget.onPressed!();
                },
          child: ExcludeSemantics(
            child: AnimatedScale(
              scale: (!disabled && _pressed) ? AppMotion.pressScale : 1.0,
              duration: reduceMotion ? Duration.zero : AppMotion.press,
              curve: AppMotion.easeOut,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, size: 16, color: textColor),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.headline(color: textColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class IconCircleButton extends StatefulWidget {
  const IconCircleButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 44.0,
    this.iconSize = 20.0,
    this.color,
    this.circle = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? color;
  final bool circle;

  @override
  State<IconCircleButton> createState() => _IconCircleButtonState();
}

class _IconCircleButtonState extends State<IconCircleButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final disabled = widget.onPressed == null;
    final reduceMotion = AppMotion.reduceMotion(context);
    final targetSize = math.max(widget.size, 44.0);
    Widget btn = Opacity(
      opacity: disabled ? 0.4 : 1.0,
      child: Semantics(
        button: true,
        enabled: !disabled,
        label: widget.tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: disabled ? null : (_) => _setPressed(true),
          onTapUp: disabled ? null : (_) => _setPressed(false),
          onTapCancel: disabled ? null : () => _setPressed(false),
          onTap: disabled
              ? null
              : () {
                  AppMotion.hapticLight();
                  widget.onPressed!();
                },
          child: AnimatedScale(
            scale: (!disabled && _pressed) ? AppMotion.pressScale : 1.0,
            duration: reduceMotion ? Duration.zero : AppMotion.press,
            curve: AppMotion.easeOut,
            child: Container(
              width: targetSize,
              height: targetSize,
              alignment: Alignment.center,
              decoration: widget.circle
                  ? BoxDecoration(
                      color: _pressed ? t.thumb : t.raised,
                      shape: BoxShape.circle,
                    )
                  : null,
              child: Icon(widget.icon, size: widget.iconSize, color: widget.color ?? t.textPrimary),
            ),
          ),
        ),
      ),
    );
    if (widget.tooltip != null) {
      btn = Tooltip(message: widget.tooltip!, child: btn);
    }
    return btn;
  }
}

class PlayButton extends StatefulWidget {
  const PlayButton({
    super.key,
    required this.playing,
    required this.onPressed,
    this.size = 72.0,
    this.semanticLabel,
  });

  final bool playing;
  final VoidCallback onPressed;
  final double size;
  final String? semanticLabel;

  @override
  State<PlayButton> createState() => _PlayButtonState();
}

class _PlayButtonState extends State<PlayButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final reduceMotion = AppMotion.reduceMotion(context);
    final targetSize = math.max(widget.size, 44.0);
    return Semantics(
      button: true,
      label: widget.semanticLabel ?? (widget.playing ? 'Pause' : 'Play'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: () {
          AppMotion.hapticLight();
          widget.onPressed();
        },
        child: AnimatedScale(
          scale: _pressed ? AppMotion.pressScale : 1.0,
          duration: reduceMotion ? Duration.zero : AppMotion.press,
          curve: AppMotion.easeOut,
          child: Container(
            width: targetSize,
            height: targetSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _pressed ? t.accentPressed : t.accent,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: t.accent.withValues(alpha: 0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              widget.playing ? AppIcons.pause : AppIcons.play,
              size: targetSize * 0.45,
              color: t.onAccent,
            ),
          ),
        ),
      ),
    );
  }
}

class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppMotion.hapticLight();
          onSelected(!selected);
        },
        child: ExcludeSemantics(
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? t.accent : t.raised,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: selected ? t.onAccent : t.textSecondary),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.subhead(color: selected ? t.onAccent : t.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SegmentedX<T> extends StatelessWidget {
  const SegmentedX({
    super.key,
    required this.values,
    required this.labels,
    required this.value,
    required this.onChanged,
  });

  factory SegmentedX.builder({
    Key? key,
    required List<T> items,
    required T selected,
    required ValueChanged<T> onSelected,
    required String Function(T) labelBuilder,
  }) {
    return SegmentedX(
      key: key,
      values: items,
      labels: items.map(labelBuilder).toList(),
      value: selected,
      onChanged: onSelected,
    );
  }

  final List<T> values;
  final List<String> labels;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    final t = Tokens.of(context);
    final reduceMotion = AppMotion.reduceMotion(context);
    final rawIndex = values.indexOf(value);
    final selectedIndex = rawIndex < 0 ? 0 : rawIndex;
    final textDirection = Directionality.of(context);

    return Container(
      key: const Key('segmented_track'),
      height: 36,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: t.raised,
        borderRadius: BorderRadius.circular(18),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segWidth = constraints.maxWidth / values.length;
          return Stack(
            children: [
              AnimatedPositioned(
                key: const Key('segmented_thumb_position'),
                left: textDirection == TextDirection.rtl
                    ? (values.length - 1 - selectedIndex) * segWidth
                    : selectedIndex * segWidth,
                top: 0,
                bottom: 0,
                width: segWidth,
                duration: reduceMotion ? Duration.zero : AppMotion.small,
                curve: AppMotion.easeOutCubic,
                child: Container(
                  key: const Key('segmented_thumb'),
                  decoration: BoxDecoration(
                    color: t.thumb,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < values.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == selectedIndex,
                        label: labels[i],
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            AppMotion.hapticLight();
                            onChanged(values[i]);
                          },
                          child: Center(
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.subhead(
                                color: i == selectedIndex ? t.onAccent : t.textSecondary,
                              ).copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class ToggleX extends StatelessWidget {
  const ToggleX({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Switch(
      value: value,
      onChanged: (v) {
        AppMotion.hapticLight();
        onChanged(v);
      },
      activeTrackColor: t.accent,
      activeThumbColor: t.onAccent,
      inactiveTrackColor: t.glassCard,
      inactiveThumbColor: t.textSecondary,
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    );
  }
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 64.0,
    this.strokeWidth = 6.0,
    this.color,
    this.backgroundColor,
    this.child,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? backgroundColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            strokeWidth: strokeWidth,
            color: color ?? t.accent,
            backgroundColor: backgroundColor ?? t.line,
            strokeCap: StrokeCap.round,
          ),
          ?child,
        ],
      ),
    );
  }
}

class LinearProgressX extends StatelessWidget {
  const LinearProgressX({
    super.key,
    required this.progress,
    this.height = 4.0,
    this.color,
    this.backgroundColor,
  });

  final double progress;
  final double height;
  final Color? color;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        value: progress.clamp(0.0, 1.0),
        minHeight: height,
        color: color ?? t.accent,
        backgroundColor: backgroundColor ?? t.line,
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({
    super.key,
    required this.title,
    this.trailing,
    this.onTrailingTap,
  });

  final String title;
  final Widget? trailing;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(title, style: AppType.title2(color: t.textPrimary)),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTrailingTap,
              child: trailing!,
            ),
          ],
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
    this.action,
  });

  final String title;
  final String subtitle;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 48, color: t.textTertiary),
              const SizedBox(height: 16),
            ],
            Text(title, style: AppType.title2(color: t.textPrimary), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(subtitle, style: AppType.body(color: t.textSecondary), textAlign: TextAlign.center),
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class Skeleton extends StatefulWidget {
  const Skeleton({
    super.key,
    this.width,
    this.height,
    this.radius = 12.0,
  });

  final double? width;
  final double? height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final opacity = 0.04 + _anim.value * 0.08;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: opacity),
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(color: t.edge),
          ),
        );
      },
    );
  }
}

/// Settings tile leading icon square with rounded corners.
class SettingsTileIcon extends StatelessWidget {
  const SettingsTileIcon({
    super.key,
    required this.icon,
    required this.color,
    this.size = 30.0,
    this.iconSize = 18.0,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

/// Inset-grouped list row with standard leading, title, subtitle, and trailing slots.
class ListRowX extends StatelessWidget {
  const ListRowX({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.leadingWidth,
    this.dividerInset,
    this.trailing,
    this.onTap,
    this.showDivider = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final double? leadingWidth;
  final double? dividerInset;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;
  final EdgeInsetsGeometry padding;

  static const double _leadingGap = 14.0;

  double _resolveDividerInset(TextDirection textDirection) {
    if (dividerInset != null) return dividerInset!;
    final resolved = padding.resolve(textDirection);
    final startPad = textDirection == TextDirection.rtl ? resolved.right : resolved.left;
    if (leading == null) return startPad;
    final inferredWidth = leadingWidth ?? _inferLeadingWidth(leading!);
    return startPad + inferredWidth + _leadingGap;
  }

  static double _inferLeadingWidth(Widget widget) {
    if (widget is SettingsTileIcon) return widget.size;
    if (widget is Cover) return widget.width ?? 40.0;
    if (widget is SizedBox && widget.width != null) return widget.width!;
    if (widget is ConstrainedBox && widget.constraints.minWidth > 0) {
      return widget.constraints.minWidth;
    }
    if (widget is Container && widget.constraints != null && widget.constraints!.minWidth > 0) {
      return widget.constraints!.minWidth;
    }
    if (widget is ClipRRect && widget.child != null) {
      return _inferLeadingWidth(widget.child!);
    }
    return 30.0;
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final textDirection = Directionality.of(context);
    Widget row = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: padding,
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: _leadingGap),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.body(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppType.subhead(color: t.textSecondary).copyWith(fontWeight: FontWeight.w400),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );

    if (onTap != null) {
      row = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppMotion.hapticLight();
          onTap!();
        },
        child: row,
      );
    }

    if (showDivider) {
      row = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row,
          Padding(
            padding: EdgeInsetsDirectional.only(start: _resolveDividerInset(textDirection)),
            child: Divider(
              key: const Key('list_row_divider'),
              height: 1,
              thickness: 0.5,
              color: t.edge,
            ),
          ),
        ],
      );
    }

    return row;
  }
}

/// Cupertino-style large title scaffold that collapses a 34/40 Inter 800 large title
/// into a centred 17/22 Inter 600 glass header upon scrolling.
class LargeTitleScaffold extends StatelessWidget {
  const LargeTitleScaffold({
    super.key,
    required this.title,
    required this.slivers,
    this.actions = const [],
    this.leading,
    this.controller,
  });

  final String title;
  final List<Widget> slivers;
  final List<Widget> actions;
  final Widget? leading;
  final ScrollController? controller;

  static const double _expandedHeight = 120.0;
  static const double _collapseThreshold = 0.65;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final canPop = Navigator.maybeOf(context)?.canPop() ?? false;
    final effectiveLeading = leading ??
        (canPop
            ? IconCircleButton(
                icon: AppIcons.back,
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null);

    return Scaffold(
      backgroundColor: t.bg,
      body: CustomScrollView(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        slivers: [
          SliverAppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            pinned: true,
            automaticallyImplyLeading: false,
            toolbarHeight: kToolbarHeight,
            expandedHeight: _expandedHeight,
            leading: effectiveLeading,
            actions: actions,
            flexibleSpace: LayoutBuilder(
              builder: (context, constraints) {
                final topInset = MediaQuery.paddingOf(context).top;
                final minExtent = kToolbarHeight + topInset;
                final maxExtent = _expandedHeight + topInset;
                final span = math.max(1.0, maxExtent - minExtent);
                final progress = ((maxExtent - constraints.biggest.height) / span).clamp(0.0, 1.0);
                final collapsed = progress >= _collapseThreshold;
                final reduceMotion = AppMotion.reduceMotion(context);

                final leadingSide = effectiveLeading != null ? 56.0 : 16.0;
                final actionsSide = actions.isNotEmpty ? (actions.length * 48.0 + 12.0) : 16.0;
                final symmetricSide = math.max(leadingSide, actionsSide);

                final expandedOpacity = reduceMotion
                    ? 1.0
                    : (1.0 - (progress / _collapseThreshold)).clamp(0.0, 1.0);
                final collapsedOpacity = reduceMotion
                    ? 1.0
                    : ((progress - _collapseThreshold) / (1.0 - _collapseThreshold)).clamp(0.0, 1.0);

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (collapsed)
                      _CollapsedGlassHeaderSurface(
                        key: const Key('large_title_glass_bar'),
                        opacity: collapsedOpacity,
                      ),
                    if (collapsed)
                      Positioned(
                        top: topInset,
                        left: symmetricSide,
                        right: symmetricSide,
                        height: kToolbarHeight,
                        child: Opacity(
                          opacity: collapsedOpacity,
                          child: Center(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppType.headline(color: t.textPrimary),
                            ),
                          ),
                        ),
                      )
                    else
                      PositionedDirectional(
                        start: 20,
                        end: 20,
                        bottom: 12,
                        child: Opacity(
                          opacity: expandedOpacity,
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.display(color: t.textPrimary),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          ...slivers,
        ],
      ),
    );
  }
}

class _CollapsedGlassHeaderSurface extends StatefulWidget {
  const _CollapsedGlassHeaderSurface({
    super.key,
    required this.opacity,
  });

  final double opacity;

  @override
  State<_CollapsedGlassHeaderSurface> createState() => _CollapsedGlassHeaderSurfaceState();
}

class _CollapsedGlassHeaderSurfaceState extends State<_CollapsedGlassHeaderSurface> {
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
    final shouldBlur = _registered && GlassPolicy.blurEnabled;
    final bar = Container(
      decoration: BoxDecoration(
        color: shouldBlur ? t.glassFloat : t.surfaceSolid.withValues(alpha: 0.94),
        border: Border(
          bottom: BorderSide(color: t.edge, width: 0.5),
        ),
      ),
    );

    return Opacity(
      opacity: widget.opacity,
      child: ClipRect(
        child: shouldBlur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: bar,
              )
            : bar,
      ),
    );
  }
}
