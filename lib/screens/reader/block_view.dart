import 'dart:io';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/glass.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../core/type.dart';
import '../../core/ui.dart';
import '../../models/annotations.dart';
import '../../models/doc.dart';

enum SelAction { highlight, unmark, bookmark, note, explain, define, quote, copy, find, speak }

typedef OnSelection = void Function(SelAction action, int block, int start, int end, String text, {int color});

/// Resolved typography and colours for the reading surface.
class ReaderStyle {
  ReaderStyle._(this.surface, this.body, this.paraGap, this.margin, this.align, this.indent, this.images, this.muted);

  factory ReaderStyle.of(Settings s, Surface surface, {double scale = 1}) {
    final body = GoogleFonts.getFont(
      s.fontFamily,
      fontSize: s.fontSize * scale,
      height: s.lineHeight,
      letterSpacing: s.letterSpacing,
      fontWeight: FontWeight.values[((s.fontWeight ~/ 100) - 1).clamp(0, 8)],
      color: surface.fg,
    );
    return ReaderStyle._(surface, body, s.paragraphSpacing * s.fontSize * scale, s.margin, s.justify ? TextAlign.justify : TextAlign.left, s.indentParagraphs, s.showImages,
        surface.fg.withValues(alpha: .55));
  }

  final Surface surface;
  final TextStyle body;
  final double paraGap;
  final double margin;
  final TextAlign align;
  final bool indent;
  final bool images;
  final Color muted;

  TextStyle heading(int level) => body.copyWith(
        fontSize: body.fontSize! * switch (level) { <= 1 => 1.65, 2 => 1.38, 3 => 1.18, _ => 1.05 },
        fontWeight: FontWeight.w700,
        height: 1.22,
        letterSpacing: -.3,
      );
}

class BlockView extends StatelessWidget {
  const BlockView({
    super.key,
    required this.block,
    required this.index,
    required this.style,
    required this.highlights,
    required this.onSelection,
    this.search,
    this.speaking = false,
    this.bookmarked = false,
  });

  final Block block;
  final int index;
  final ReaderStyle style;
  final List<Highlight> highlights;
  final OnSelection onSelection;
  final String? search;
  final bool speaking;
  final bool bookmarked;

  @override
  Widget build(BuildContext context) {
    final s = style;
    Widget child;
    switch (block.type) {
      case BlockType.image:
        if (!s.images || block.image == null) return const SizedBox.shrink();
        child = GestureDetector(
          onTap: () => _viewImage(context, block.image!),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .6),
            child: Center(
              child: Image.file(File(block.image!), fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  color: s.surface.dark ? Colors.white.withValues(alpha: .88) : null, colorBlendMode: s.surface.dark ? BlendMode.modulate : null),
            ),
          ),
        );
      case BlockType.rule:
        child = Center(child: Text('· · ·', style: s.body.copyWith(color: s.muted, letterSpacing: 6)));
      case BlockType.heading:
        child = Padding(
          padding: EdgeInsets.only(top: s.paraGap * (block.level <= 2 ? 2.2 : 1.2), bottom: s.paraGap * .4),
          child: _text(context, s.heading(block.level), TextAlign.left, 0),
        );
      case BlockType.quote:
        child = Container(
          padding: const EdgeInsets.only(left: 16),
          decoration: BoxDecoration(border: Border(left: BorderSide(color: Settings.i.signalOn(s.surface.fg), width: 2))),
          child: _text(context, s.body.copyWith(fontStyle: FontStyle.italic, color: s.surface.fg.withValues(alpha: .8)), s.align, 0),
        );
      case BlockType.paragraph:
        child = _text(context, s.body, s.align, s.indent ? 1 : 0);
    }

    return Container(
      padding: EdgeInsets.fromLTRB(s.margin, 0, s.margin, s.paraGap),
      decoration: speaking ? BoxDecoration(border: Border(left: BorderSide(color: Settings.i.signalOn(s.surface.fg), width: 3))) : null,
      child: bookmarked
          ? Stack(clipBehavior: Clip.none, children: [
              child,
              Positioned(right: -s.margin + 4, top: 4, child: Icon(LucideIcons.bookmark, size: 14, color: Settings.i.signalOn(s.surface.fg))),
            ])
          : child,
    );
  }

  /// [prefix] is the number of indent characters prepended (offset-corrected for selection).
  Widget _text(BuildContext context, TextStyle base, TextAlign align, int prefix) {
    final text = displayBullets(block.text);
    final spans = <InlineSpan>[];
    if (prefix > 0) spans.add(const TextSpan(text: ' '));

    // Paint ranges: highlights, then search hits.
    final marks = <(int, int, Color)>[
      for (final h in highlights) (h.start.clamp(0, text.length), h.end.clamp(0, text.length), highlightColor(h.color).withValues(alpha: style.surface.dark ? .38 : .55)),
    ];
    if (search != null && search!.length > 1) {
      final lower = text.toLowerCase();
      final q = search!.toLowerCase();
      var i = lower.indexOf(q);
      while (i >= 0) {
        marks.add((i, i + q.length, Settings.i.signalOn(style.surface.fg).withValues(alpha: .45)));
        i = lower.indexOf(q, i + q.length);
      }
    }
    marks.sort((a, b) => a.$1.compareTo(b.$1));

    var pos = 0;
    for (final (a, b, c) in marks) {
      if (b <= pos) continue;
      final start = a < pos ? pos : a;
      if (start > pos) spans.add(TextSpan(text: text.substring(pos, start)));
      spans.add(TextSpan(text: text.substring(start, b), style: TextStyle(backgroundColor: c)));
      pos = b;
    }
    if (pos < text.length) spans.add(TextSpan(text: text.substring(pos)));

    return SelectableText.rich(
      TextSpan(style: base, children: spans),
      textAlign: align,
      contextMenuBuilder: (ctx, state) {
        final value = state.textEditingValue;
        final sel = value.selection;
        final a = (sel.start - prefix).clamp(0, text.length);
        final b = (sel.end - prefix).clamp(0, text.length);
        final chosen = b > a ? text.substring(a, b) : '';
        final hit = highlights.where((h) => h.start < b && a < h.end).firstOrNull;
        return SelectionMenu(
          anchors: state.contextMenuAnchors,
          marked: hit?.color,
          onAction: (action, {int color = 0}) {
            state.hideToolbar();
            state.userUpdateTextEditingValue(value.copyWith(selection: TextSelection.collapsed(offset: sel.end)), SelectionChangedCause.toolbar);
            if (chosen.trim().isNotEmpty || action == SelAction.unmark) onSelection(action, index, a, b, chosen.trim(), color: color);
          },
        );
      },
    );
  }

  void _viewImage(BuildContext context, String path) {
    Navigator.of(context).push(PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black87,
      pageBuilder: (ctx, _, _) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: InteractiveViewer(maxScale: 6, child: Center(child: Image.file(File(path)))),
      ),
    ));
  }
}

/// The reader selection toolbar: a glass capsule with five highlight colours, then the actions.
/// "More" expands the secondary actions (bookmark, quote card, find, speak).
class SelectionMenu extends StatefulWidget {
  const SelectionMenu({super.key, required this.anchors, required this.onAction, this.marked, this.compact = false});

  final TextSelectionToolbarAnchors anchors;
  final void Function(SelAction action, {int color}) onAction;

  /// Colour of an existing highlight under the selection, if any.
  final int? marked;
  final bool compact;

  @override
  State<SelectionMenu> createState() => _SelectionMenuState();
}

class _SelectionMenuState extends State<SelectionMenu> {
  bool _more = false;

  void _run(SelAction action, {int color = 0}) {
    haptic();
    widget.onAction(action, color: color);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final top = MediaQuery.paddingOf(context).top + 8;
    final above = widget.anchors.primaryAnchor - Offset(8, top + 6);
    final below = (widget.anchors.secondaryAnchor ?? widget.anchors.primaryAnchor) - Offset(8, top - 18);
    final marked = widget.marked;

    final actions = <(SelAction, String, IconData)>[
      (SelAction.explain, 'Explain', LucideIcons.sparkles),
      (SelAction.define, 'Define', LucideIcons.bookOpen),
      (SelAction.note, 'Note', LucideIcons.penLine),
      (SelAction.copy, 'Copy', LucideIcons.copy),
    ];
    final more = <(SelAction, String, IconData)>[
      if (marked != null) (SelAction.unmark, 'Remove highlight', LucideIcons.eraser),
      (SelAction.bookmark, 'Bookmark', LucideIcons.bookmarkPlus),
      (SelAction.quote, 'Quote card', LucideIcons.quote),
      if (!widget.compact) (SelAction.find, 'Find', LucideIcons.search),
      (SelAction.speak, 'Speak', LucideIcons.volume2),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(8, top, 8, 8),
      child: CustomSingleChildLayout(
        delegate: TextSelectionToolbarLayoutDelegate(anchorAbove: above, anchorBelow: below, fitsAbove: widget.anchors.primaryAnchor.dy > top + 110),
        child: Material(
          type: MaterialType.transparency,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 336),
            child: GlassFloat(
              radius: 22,
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  for (var i = 0; i < approvedHighlightColors.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: marked == i ? 'Remove ${_colourName(i)} highlight' : 'Highlight ${_colourName(i)}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _run(marked == i ? SelAction.unmark : SelAction.highlight, color: i),
                          child: SizedBox(
                            height: 44,
                            child: Center(
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: approvedHighlightColors[i],
                                  shape: BoxShape.circle,
                                  border: Border.all(color: marked == i ? t.textPrimary : Colors.transparent, width: 2.5),
                                ),
                                child: marked == i ? Icon(LucideIcons.check, size: 16, color: Colors.black.withValues(alpha: .7)) : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ]),
                Row(children: [
                  for (final (a, label, icon) in actions) _actionSlot(context, icon, label, () => _run(a), color: a == SelAction.explain ? t.accentText : t.textPrimary),
                  _actionSlot(context, _more ? LucideIcons.chevronUp : LucideIcons.ellipsis, 'More', () {
                    haptic();
                    setState(() => _more = !_more);
                  }, active: _more),
                ]),
                if (_more) ...[
                  const SizedBox(height: 4),
                  for (final (a, label, icon) in more)
                    Semantics(button: true, label: label, excludeSemantics: true, onTap: () => _run(a), child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _run(a),
                      child: SizedBox(
                        height: 44,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(children: [
                            Icon(icon, size: 20, color: t.textPrimary),
                            const SizedBox(width: 12),
                            Expanded(child: Text(label, style: AppType.subhead(color: t.textPrimary))),
                          ]),
                        ),
                      ),
                    )),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionSlot(BuildContext context, IconData icon, String label, VoidCallback onTap, {Color? color, bool active = false}) {
    final t = Tokens.of(context);
    final c = color ?? t.textPrimary;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 20, color: active ? t.accentText : c),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1, style: AppType.caption(color: active ? t.accentText : c).copyWith(fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  static String _colourName(int i) => const ['yellow', 'green', 'blue', 'pink', 'purple'][i.clamp(0, 4)];
}

/// PDF text often carries Symbol-font bullets as private-use code points (U+F0B7 and kin), which
/// the reader font has no glyph for, so they paint as empty boxes. Swap them for U+2022
/// one code unit for one, so highlight, search and selection offsets stay valid.
String displayBullets(String s) => s.replaceAll(RegExp('[\uF0A7\uF0B7\uF076]'), '\u2022');
