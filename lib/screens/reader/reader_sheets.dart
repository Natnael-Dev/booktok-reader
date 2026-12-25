import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_ai/omni_ai.dart' show DeviceSpeech;
import 'package:screen_brightness/screen_brightness.dart';

import '../../core/color_picker.dart';
import '../../core/motion.dart';
import '../../core/net_image.dart';
import '../../core/search_box.dart';
import '../../core/settings.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../models/annotations.dart';
import '../../models/book.dart';
import '../../models/doc.dart';
import '../../services/library.dart';
import '../../services/metadata.dart';
import '../../services/speech.dart';
import '../listen_sheet.dart';
import '../quote_card.dart';
import 'reader_screen.dart' show ReadMode;

// ======================= SHARED PIECES =======================

/// Fonts shown as tiles in the Type sheet. The rest live under Customise.
const typeFontTiles = <String>['Literata', 'Source Serif 4', 'EB Garamond', 'Crimson Pro'];

/// One density preset: the three values that move together.
class ReaderDensity {
  const ReaderDensity(this.name, this.lineHeight, this.paragraphSpacing, this.margin);
  final String name;
  final double lineHeight;
  final double paragraphSpacing;
  final double margin;
}

/// Compact, Comfortable (today's defaults), Airy.
const readerDensities = <ReaderDensity>[
  ReaderDensity('Compact', 1.4, 0.6, 16),
  ReaderDensity('Comfortable', 1.6, 0.9, 24),
  ReaderDensity('Airy', 1.8, 1.2, 32),
];

/// Index of the density preset the settings match, or -1 when they match none.
int readerDensityIndex(Settings s) {
  for (var i = 0; i < readerDensities.length; i++) {
    final d = readerDensities[i];
    if ((s.lineHeight - d.lineHeight).abs() < .005 && (s.paragraphSpacing - d.paragraphSpacing).abs() < .005 && (s.margin - d.margin).abs() < .5) {
      return i;
    }
  }
  return -1;
}

/// Writes a density preset's leading, paragraph gap and margins.
void applyReaderDensity(Settings s, int index) {
  final d = readerDensities[index];
  s.lineHeight = d.lineHeight;
  s.paragraphSpacing = d.paragraphSpacing;
  s.margin = d.margin;
}

/// A surface tile sets the day or night slot and turns Auto off.
/// Dark surfaces go to the night slot, light ones to the day slot.
void applyReaderSurface(Settings s, Surface sf) {
  s.nightFollowsSystem = false;
  if (sf.dark) {
    s.nightSurface = sf.id;
    s.night = true;
  } else {
    s.daySurface = sf.id;
    s.night = false;
  }
}

/// Plain text from a dictionary snippet. Drops CSS and markup the HTML parser keeps as text,
/// such as `.mw-parser-output .defdate{font-size:smaller}`, and decodes common entities.
String cleanDictionaryText(String raw) {
  final s = raw
      .replaceAll(RegExp(r'<(style|script)\b[^>]*>.*?</\1\s*>', caseSensitive: false, dotAll: true), ' ')
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'[^\s{}]*\{[^{}]*\}'), ' ')
      .replaceAll(RegExp(r'\.mw-[\w-]+'), ' ')
      .replaceAll('[[', '')
      .replaceAll(']]', '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Section caption inside a sheet: 13/600, secondary ink, sentence case.
class _Caption extends StatelessWidget {
  const _Caption(this.text, {this.color, this.size = 13});
  final String text;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => Text(text, style: TextStyle(color: color ?? Tokens.of(context).textSecondary, fontSize: size, fontWeight: FontWeight.w600));
}

/// A collapsible row: accent title and a chevron, then the body when open.
class _Disclosure extends StatefulWidget {
  const _Disclosure({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  State<_Disclosure> createState() => _DisclosureState();
}

class _DisclosureState extends State<_Disclosure> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Semantics(
        button: true,
        expanded: _open,
        label: widget.title,
        child: InkWell(
          onTap: () {
            haptic();
            setState(() => _open = !_open);
          },
          child: SizedBox(
            height: 44,
            child: Row(children: [
              Expanded(child: Text(widget.title, style: TextStyle(color: t.accentText, fontSize: 15, fontWeight: FontWeight.w600))),
              Icon(_open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 20, color: t.accentText),
            ]),
          ),
        ),
      ),
      AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.small,
        alignment: Alignment.topCenter,
        child: _open ? Padding(padding: const EdgeInsets.only(top: 4, bottom: 8), child: widget.child) : const SizedBox(width: double.infinity),
      ),
    ]);
  }
}

/// Rows separated by inset dividers, none after the last one.
List<Widget> _dividedRows(List<Widget> rows, Tokens t, {double indent = 20}) => [
      for (var i = 0; i < rows.length; i++) ...[
        rows[i],
        if (i < rows.length - 1) Divider(height: 1, thickness: 1, indent: indent, endIndent: 0, color: t.line),
      ],
    ];

// ======================= TYPE =======================

class TypeControls extends StatefulWidget {
  const TypeControls({super.key, this.layout, this.onLayout, this.pdf = false});

  /// The reader's current layout. The layout control shows only when [onLayout] is set.
  final ReadMode? layout;
  final ValueChanged<ReadMode>? onLayout;

  /// Whether the book is a PDF, which adds the original-page layout.
  final bool pdf;

  @override
  State<TypeControls> createState() => _TypeControlsState();
}

class _TypeControlsState extends State<TypeControls> {
  late ReadMode _layout = widget.layout ?? ReadMode.scroll;

  Widget _sizeButton(BuildContext context, {required double glyph, required String tooltip, required VoidCallback onTap}) {
    final t = Tokens.of(context);
    return Semantics(
      button: true,
      label: tooltip,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          haptic();
          onTap();
        },
        child: SizedBox(width: 44, height: 44, child: Center(child: Text('A', style: TextStyle(color: t.textPrimary, fontSize: glyph, fontWeight: FontWeight.w600)))),
      ),
    );
  }

  Widget _fontTile(BuildContext context, String f, bool selected, VoidCallback onTap) {
    final t = Tokens.of(context);
    return SizedBox(
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Semantics(
          button: true,
          selected: selected,
          label: f,
          child: GestureDetector(
            onTap: () {
              haptic();
              onTap();
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 76),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: selected ? t.accentTint : t.raised,
                borderRadius: t.br,
                border: selected ? Border.all(color: t.accent, width: 2) : null,
              ),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Aa', style: GoogleFonts.getFont(f, fontSize: 22, color: t.textPrimary)),
                const SizedBox(height: 8),
                Text(f, style: TextStyle(color: t.textSecondary, fontSize: 13)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        final density = readerDensityIndex(s);
        final moreFonts = readerFonts.where((f) => !typeFontTiles.contains(f)).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            _sizeButton(context, glyph: 14, tooltip: 'Smaller text', onTap: () => s.fontSize = (s.fontSize - 1).clamp(11.0, 40.0)),
            Expanded(
              child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Text(s.fontSize.toStringAsFixed(0), style: TextStyle(color: t.textPrimary, fontSize: 28, fontWeight: FontWeight.w600)),
                const SizedBox(width: 4),
                _Caption('pt'),
              ]),
            ),
            _sizeButton(context, glyph: 24, tooltip: 'Larger text', onTap: () => s.fontSize = (s.fontSize + 1).clamp(11.0, 40.0)),
          ]),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, constraints) {
            final columns = constraints.maxWidth >= 640 ? 4 : 2;
            return Wrap(runSpacing: 8, children: [
              for (final f in typeFontTiles)
                SizedBox(width: constraints.maxWidth / columns,
                  child: _fontTile(context, f, s.fontFamily == f, () => s.fontFamily = f)),
            ]);
          }),
          const SizedBox(height: 16),
          Segmented<int>(
            values: const [0, 1, 2],
            labels: [for (final d in readerDensities) d.name],
            value: density,
            onChanged: (i) => applyReaderDensity(s, i),
          ),
          if (density < 0)
            const Padding(padding: EdgeInsets.only(top: 6), child: _Caption('Custom spacing. Pick a preset to replace it.', size: 12)),
          if (widget.onLayout != null) ...[
            const SizedBox(height: 16),
            const _Caption('Layout'),
            const SizedBox(height: 8),
            Segmented<ReadMode>(
              values: [ReadMode.scroll, ReadMode.swipe, if (widget.pdf) ReadMode.pdf],
              labels: ['Scroll', 'Swipe', if (widget.pdf) 'PDF original'],
              value: _layout,
              onChanged: (m) {
                setState(() => _layout = m);
                widget.onLayout!(m);
              },
            ),
          ],
          const SizedBox(height: 8),
          _Disclosure(
            title: 'Customise',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              SliderRow(label: 'Line spacing', value: s.lineHeight, min: 1.1, max: 2.4, divisions: 26, format: (v) => v.toStringAsFixed(2), onChanged: (v) => s.lineHeight = v),
              SliderRow(label: 'Paragraph gap', value: s.paragraphSpacing, min: 0, max: 2.5, divisions: 25, format: (v) => v.toStringAsFixed(1), onChanged: (v) => s.paragraphSpacing = v),
              SliderRow(label: 'Letter spacing', value: s.letterSpacing, min: -1, max: 3, divisions: 40, format: (v) => v.toStringAsFixed(1), onChanged: (v) => s.letterSpacing = v),
              SliderRow(label: 'Weight', value: s.fontWeight.toDouble(), min: 300, max: 700, divisions: 4, format: (v) => v.round().toString(), onChanged: (v) => s.fontWeight = v.round()),
              SliderRow(label: 'Margins', value: s.margin, min: 8, max: 72, divisions: 32, format: (v) => v.round().toString(), onChanged: (v) => s.margin = v),
              const SizedBox(height: 8),
              Segmented<bool>(values: const [false, true], labels: const ['Ragged', 'Justified'], value: s.justify, onChanged: (v) => s.justify = v),
              ToggleRow(label: 'Indent paragraphs', value: s.indentParagraphs, onChanged: (v) => s.indentParagraphs = v),
              ToggleRow(label: 'Show images', value: s.showImages, onChanged: (v) => s.showImages = v),
              const SizedBox(height: 8),
              const _Caption('More fonts'),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final f in moreFonts) Tag(f, filled: s.fontFamily == f, onTap: () => s.fontFamily = f),
              ]),
            ]),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => s.reset(Settings.readerKeys),
              child: Text('Reset', style: TextStyle(color: t.accentText, fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ]);
      },
    );
  }
}

// ======================= APPEARANCE =======================

/// The five reading surfaces the Appearance sheet leads with.
const _mainSurfaceIds = <String>['paper', 'sepia', 'concrete', 'graphite', 'oled'];

/// Older surfaces, still selectable under More surfaces.
const _legacySurfaceIds = <String>['white', 'fog', 'sage', 'slate'];

Surface _surfaceById(String id) => surfaces.firstWhere((x) => x.id == id);

/// Tile captions as the mockup names them. The stored surface names stay as they are.
const _tileNames = <String, String>{'concrete': 'Gray', 'graphite': 'Night'};

String _tileName(Surface sf) => _tileNames[sf.id] ?? sf.name;

class LightControls extends StatefulWidget {
  const LightControls({super.key});

  @override
  State<LightControls> createState() => _LightControlsState();
}

class _LightControlsState extends State<LightControls> {
  double? _b;

  @override
  void initState() {
    super.initState();
    ScreenBrightness.instance.application.then((v) => mounted ? setState(() => _b = v) : null).catchError((_) => 0.5);
  }

  Widget _tile(BuildContext context, Surface sf, bool selected, VoidCallback onTap) {
    final t = Tokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: _tileName(sf),
      child: GestureDetector(
        onTap: () {
          haptic();
          onTap();
        },
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: sf.bg, borderRadius: t.br, border: selected ? Border.all(color: t.accent, width: 2) : null),
            child: Text('Aa', style: TextStyle(color: sf.fg, fontWeight: FontWeight.w700, fontSize: 18)),
          ),
          const SizedBox(height: 6),
          Text(_tileName(sf), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: selected ? t.accentText : t.textSecondary, fontSize: 12, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        final custom = Surface('custom', 'Custom', s.customBg, s.customFg, dark: s.customBg.computeLuminance() < .35);
        final systemDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
        final active = s.surfaceFor(systemDark).id;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            for (final id in _mainSurfaceIds)
              Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: _tile(context, _surfaceById(id), active == id, () => applyReaderSurface(s, _surfaceById(id))))),
          ]),
          const SizedBox(height: 8),
          ToggleRow(label: 'Auto', hint: 'Follow my phone', value: s.nightFollowsSystem, onChanged: (v) => s.nightFollowsSystem = v),
          SliderRow(
            label: 'Brightness',
            icon: LucideIcons.sun,
            value: _b ?? .5,
            min: 0,
            max: 1,
            format: (v) => '${(v * 100).round()}',
            onChanged: (v) {
              setState(() => _b = v);
              ScreenBrightness.instance.setApplicationScreenBrightness(v);
            },
          ),
          SliderRow(label: 'Warmth', icon: LucideIcons.flame, value: s.warmth, min: 0, max: .6, format: (v) => '${(v * 100).round()}', onChanged: (v) => s.warmth = v),
          const SizedBox(height: 4),
          _Disclosure(
            title: 'More surfaces',
            child: Wrap(spacing: 10, runSpacing: 12, children: [
              for (final id in _legacySurfaceIds)
                SizedBox(width: 72, child: _tile(context, _surfaceById(id), active == id, () => applyReaderSurface(s, _surfaceById(id)))),
              SizedBox(width: 72, child: _tile(context, custom, active == 'custom', () => applyReaderSurface(s, custom))),
            ]),
          ),
          _Disclosure(
            title: 'Advanced',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              ToggleRow(label: 'Night mode', value: s.night, onChanged: (v) => s.night = v),
              SliderRow(label: 'Super dim', icon: LucideIcons.moon, value: s.dim, min: 0, max: .8, format: (v) => '${(v * 100).round()}', onChanged: (v) => s.dim = v),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    ScreenBrightness.instance.resetApplicationScreenBrightness();
                    ScreenBrightness.instance.application.then((v) => setState(() => _b = v));
                  },
                  child: Text('Use system brightness', style: TextStyle(color: t.accentText, fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 8),
              const _Caption('Custom surface'),
              ColorRow(label: 'Page colour', color: s.customBg, onChanged: (c) => s.customBg = c),
              ColorRow(label: 'Ink colour', color: s.customFg, onChanged: (c) => s.customFg = c),
            ]),
          ),
        ]);
      },
    );
  }
}

// ======================= MOTION =======================

class MotionControls extends StatelessWidget {
  const MotionControls({super.key, this.showListen = true});

  /// Off where read-aloud has its own page.
  final bool showListen;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          const _Caption('Auto-scroll'),
          SliderRow(label: 'Speed', value: s.autoScrollSpeed, min: 5, max: 300, format: (v) => '${v.round()}px', onChanged: (v) => s.autoScrollSpeed = v),
          ToggleRow(label: 'Pause while touching', value: s.autoScrollPauseOnTouch, onChanged: (v) => s.autoScrollPauseOnTouch = v),
          const SizedBox(height: 12),
          const _Caption('Gestures'),
          const SizedBox(height: 8),
          Row(children: [SizedBox(width: 96, child: Text('Brightness', style: TextStyle(color: t.textPrimary, fontSize: 14.5))), Expanded(child: _EdgePicker(value: s.brightnessEdge, onChanged: (v) => s.brightnessEdge = v))]),
          const SizedBox(height: 8),
          Row(children: [SizedBox(width: 96, child: Text('Font size', style: TextStyle(color: t.textPrimary, fontSize: 14.5))), Expanded(child: _EdgePicker(value: s.fontSizeEdge, onChanged: (v) => s.fontSizeEdge = v))]),
          ToggleRow(label: 'Tap zones', hint: 'Tap top or bottom to turn pages, centre for controls', value: s.tapZones, onChanged: (v) => s.tapZones = v),
          ToggleRow(label: 'Volume keys turn pages', hint: 'They change the volume while audio plays.', value: s.volumePaging, onChanged: (v) => s.volumePaging = v),
          if (s.volumePaging) ...[
            const SizedBox(height: 4),
            const _Caption('Next page'),
            const SizedBox(height: 8),
            Segmented<bool>(values: const [false, true], labels: const ['Volume down', 'Volume up'], value: s.volumePagingSwapped, onChanged: (v) => s.volumePagingSwapped = v),
            const SizedBox(height: 8),
          ],
          ToggleRow(label: 'Keep screen awake', value: s.keepAwake, onChanged: (v) => s.keepAwake = v),
          ToggleRow(label: 'Immersive (hide system bars)', value: s.immersive, onChanged: (v) => s.immersive = v),
          ToggleRow(label: 'Status line', hint: 'Chapter, progress and clock while reading', value: s.showReaderHud, onChanged: (v) => s.showReaderHud = v),
          ToggleRow(label: 'Clock in status line', value: s.showClock, onChanged: (v) => s.showClock = v),
          _Disclosure(
            title: 'Advanced swipe',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              const _Caption('Swipe mode'),
              const SizedBox(height: 8),
              const SwipeControls(compact: true),
              SliderRow(label: 'Auto WPM', value: s.swipeWpm.toDouble(), min: 100, max: 600, divisions: 50, format: (v) => '${v.round()}', onChanged: (v) => s.swipeWpm = v.round()),
              ToggleRow(label: 'Auto-advance cards', value: s.swipeAuto, onChanged: (v) => s.swipeAuto = v),
              ToggleRow(label: 'Swipe sideways', hint: 'Horizontal instead of vertical', value: s.swipeHorizontal, onChanged: (v) => s.swipeHorizontal = v),
            ]),
          ),
          if (showListen) ...[
            const SizedBox(height: 12),
            const _Caption('Listen'),
            const SizedBox(height: 8),
            Panel(
              onTap: () => showListenSheet(context, play: false),
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Text('Voice', style: TextStyle(color: t.textPrimary, fontSize: 14.5)),
                const Spacer(),
                Flexible(child: Text(Speech.summary, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textSecondary, fontSize: 13))),
                const SizedBox(width: 6),
                Icon(LucideIcons.chevronRight, size: 18, color: t.textSecondary),
              ]),
            ),
            SliderRow(label: 'Voice rate', value: s.ttsRate, min: .2, max: 1, format: (v) => v.toStringAsFixed(2), onChanged: (v) => s.ttsRate = v),
            SliderRow(label: 'Pitch', value: s.ttsPitch, min: .5, max: 2, format: (v) => v.toStringAsFixed(2), onChanged: (v) => s.ttsPitch = v),
          ],
        ]);
      },
    );
  }
}

/// Card size for swipe mode: fill the screen, or a fixed number of words.
class SwipeControls extends StatelessWidget {
  const SwipeControls({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (!compact) ...[
            _Caption('Card size', color: t.accentText),
            const SizedBox(height: 12),
          ],
          Segmented<bool>(values: const [true, false], labels: const ['Fit to screen', 'Fixed words'], value: s.swipeFit, onChanged: (v) => s.swipeFit = v),
          const SizedBox(height: 6),
          if (s.swipeFit)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text('Each card holds as much as fits on screen at your text size.', style: TextStyle(color: t.textSecondary, fontSize: 12.5)),
            )
          else ...[
            SliderRow(label: 'Words/card', value: s.swipeWords.toDouble(), min: 30, max: 400, divisions: 37, format: (v) => '${v.round()}', onChanged: (v) => s.swipeWords = v.round()),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (n, l) in const [(60, 'Short'), (120, 'Medium'), (200, 'Long'), (320, 'Page')]) Tag('$l · $n', filled: s.swipeWords == n, onTap: () => s.swipeWords = n),
            ]),
            const SizedBox(height: 4),
          ],
          SliderRow(label: 'Text scale', value: s.swipeFontScale, min: .8, max: 1.8, divisions: 20, format: (v) => '${v.toStringAsFixed(2)}×', onChanged: (v) => s.swipeFontScale = v),
        ]);
      },
    );
  }
}

class _EdgePicker extends StatelessWidget {
  const _EdgePicker({required this.value, required this.onChanged});
  final EdgeSide value;
  final ValueChanged<EdgeSide> onChanged;

  @override
  Widget build(BuildContext context) =>
      Segmented<EdgeSide>(values: EdgeSide.values, labels: const ['Left', 'Right', 'Both', 'Off'], value: value, onChanged: onChanged);
}

// ======================= NAVIGATOR (CONTENTS / MARKS / NOTES / FIND) =======================

Future<void> showNavigator(BuildContext context, {required Book book, required ParsedDoc doc, required int current, required void Function(int block, {String? search}) onJump, int tab = 0, String? query}) {
  return showSheet(context, scroll: false, maxHeight: .9, builder: (ctx) => _Navigator(book: book, doc: doc, current: current, onJump: onJump, tab: tab, query: query));
}

class _Navigator extends StatefulWidget {
  const _Navigator({required this.book, required this.doc, required this.current, required this.onJump, this.tab = 0, this.query});
  final Book book;
  final ParsedDoc doc;
  final int current;
  final void Function(int block, {String? search}) onJump;
  final int tab;
  final String? query;

  @override
  State<_Navigator> createState() => _NavigatorState();
}

class _NavigatorState extends State<_Navigator> {
  late int _tab = widget.tab;
  late final _q = TextEditingController(text: widget.query ?? '');
  List<(int, String, int)> _results = [];

  @override
  void initState() {
    super.initState();
    if ((widget.query ?? '').isNotEmpty) _search(widget.query!);
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _search(String q) {
    final out = <(int, String, int)>[];
    if (q.trim().length >= 2) {
      final needle = q.toLowerCase();
      for (var i = 0; i < widget.doc.blocks.length && out.length < 300; i++) {
        final text = widget.doc.blocks[i].text;
        final at = text.toLowerCase().indexOf(needle);
        if (at >= 0) out.add((i, text, at));
      }
    }
    setState(() => _results = out);
  }

  void _go(int block, {String? search}) {
    Navigator.pop(context);
    widget.onJump(block, search: search);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget Function(BuildContext)>[_toc, _marks, _notes, _find];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        child: Segmented<int>(
          values: const [0, 1, 2, 3],
          labels: const ['Contents', 'Marks', 'Notes', 'Find'],
          value: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
      ),
      Expanded(
        child: ListenableBuilder(
          listenable: Library.i,
          builder: (context, _) => pages[_tab](context),
        ),
      ),
    ]);
  }

  Widget _toc(BuildContext context) {
    final t = Tokens.of(context);
    final toc = widget.doc.toc;
    if (toc.isEmpty) return const Center(child: _Caption('No chapters in this file'));
    final cur = widget.doc.chapterAt(widget.current);
    final total = widget.doc.wordCount == 0 ? 1 : widget.doc.wordCount;
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: toc.length,
      itemBuilder: (_, i) {
        final e = toc[i];
        final active = identical(e, cur);
        // A depth-0 entry with nested chapters after it is a part header.
        final isPart = e.depth == 0 && i + 1 < toc.length && toc[i + 1].depth > 0;
        final pct = (widget.doc.wordOffsets[e.block.clamp(0, widget.doc.blocks.length)] / total * 100).round();
        final indent = 20 + e.depth * 20.0;
        final title = Text(
          e.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: isPart
              ? TextStyle(color: t.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)
              : TextStyle(color: active ? t.accentText : t.textPrimary, fontSize: 16, fontWeight: active ? FontWeight.w600 : FontWeight.w400),
        );
        return Column(mainAxisSize: MainAxisSize.min, children: [
          InkWell(
            onTap: () => _go(e.block),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: EdgeInsets.fromLTRB(indent, 10, 20, 10),
                child: Row(children: [
                  Expanded(child: title),
                  const SizedBox(width: 12),
                  Text('$pct%', style: TextStyle(color: t.textSecondary, fontSize: 13)),
                ]),
              ),
            ),
          ),
          if (i < toc.length - 1) Divider(height: 1, thickness: 1, indent: indent, endIndent: 0, color: t.line),
        ]);
      },
    );
  }

  Widget _marks(BuildContext context) {
    final t = Tokens.of(context);
    final marks = Library.i.bookmarksFor(widget.book.id);
    if (marks.isEmpty) return const Center(child: _Caption('Tap the bookmark icon while reading'));
    return ListView(padding: const EdgeInsets.only(bottom: 16), children: _dividedRows([
      for (final m in marks)
        InkWell(
          onTap: () => _go(m.block),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.only(top: 2), child: Icon(LucideIcons.bookmark, size: 18, color: t.accentText)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m.label, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                  if (m.excerpt.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('“${m.excerpt}”', maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textSecondary, fontStyle: FontStyle.italic, height: 1.4)),
                    ),
                  const SizedBox(height: 4),
                  Text('${(m.progress * 100).toStringAsFixed(1)}%  ·  ${pad(m.createdAt.day)}.${pad(m.createdAt.month)}.${m.createdAt.year}', style: TextStyle(color: t.textTertiary, fontSize: 12)),
                ]),
              ),
              IconButton(
                tooltip: 'Share card',
                icon: Icon(LucideIcons.share, size: 18, color: t.textSecondary),
                onPressed: () => shareBookmark(context, widget.book, m, passage: widget.doc.blocks.isEmpty ? null : widget.doc.blocks[m.block.clamp(0, widget.doc.blocks.length - 1)].text),
              ),
              PopupMenuButton<String>(
                tooltip: 'More',
                onSelected: (v) async {
                  if (v == 'rename') {
                    final n = await promptText(context, title: 'Rename bookmark', initial: m.label);
                    if (n != null) Library.i.renameBookmark(m, n);
                  } else {
                    Library.i.removeBookmark(m);
                  }
                },
                itemBuilder: (_) => const [PopupMenuItem(value: 'rename', child: Text('Rename')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
              ),
            ]),
          ),
        ),
    ], t, indent: 20));
  }

  Widget _notes(BuildContext context) {
    final t = Tokens.of(context);
    final hls = Library.i.highlightsFor(widget.book.id);
    if (hls.isEmpty) return const Center(child: _Caption('Select text to highlight'));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), children: [
      for (final h in hls)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GestureDetector(
            onTap: () => _go(h.block),
            onLongPress: () => editHighlight(context, widget.book, h),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: t.raised, borderRadius: t.br),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width: 3, height: 36, color: highlightColor(h.color)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(h.text, maxLines: 4, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textPrimary, height: 1.4)),
                    if (h.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('— ${h.note}', style: TextStyle(color: t.textSecondary, fontStyle: FontStyle.italic))),
                    const SizedBox(height: 6),
                    Text(widget.doc.chapterAt(h.block)?.title ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textTertiary, fontSize: 12)),
                  ]),
                ),
                Column(children: [
                  IconButton(tooltip: 'Share card', icon: Icon(LucideIcons.share, color: t.textSecondary, size: 18), onPressed: () => shareHighlight(context, widget.book, h, chapter: widget.doc.chapterAt(h.block)?.title)),
                  IconButton(tooltip: 'Edit highlight', icon: Icon(LucideIcons.moreHorizontal, color: t.textSecondary, size: 18), onPressed: () => editHighlight(context, widget.book, h)),
                ]),
              ]),
            ),
          ),
        ),
    ]);
  }

  Widget _find(BuildContext context) {
    final t = Tokens.of(context);
    final q = _q.text.toLowerCase();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
        child: SearchBox(
          historyKey: 'find-in-book',
          controller: _q,
          autofocus: widget.tab == 3 && (widget.query ?? '').isEmpty,
          decoration: const InputDecoration(hintText: 'Search in book', prefixIcon: Icon(LucideIcons.search, size: 18)),
          onChanged: _search,
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Align(alignment: Alignment.centerLeft, child: _Caption('${_results.length}${_results.length >= 300 ? '+' : ''} results', size: 12)),
      ),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: _results.length,
          itemBuilder: (_, i) {
            final (block, text, at) = _results[i];
            final from = (at - 50).clamp(0, text.length);
            final to = (at + q.length + 70).clamp(0, text.length);
            return InkWell(
              onTap: () => _go(block, search: _q.text),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.doc.chapterAt(block)?.title ?? 'Block $block', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.accentText, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text.rich(TextSpan(style: TextStyle(color: t.textPrimary, height: 1.4), children: [
                    TextSpan(text: '${from > 0 ? '…' : ''}${text.substring(from, at)}'),
                    TextSpan(text: text.substring(at, (at + q.length).clamp(0, text.length)), style: TextStyle(backgroundColor: t.accent.withValues(alpha: .35), fontWeight: FontWeight.w700)),
                    TextSpan(text: '${text.substring((at + q.length).clamp(0, text.length), to)}${to < text.length ? '…' : ''}'),
                  ])),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

// ======================= HIGHLIGHT EDIT =======================

Future<void> editHighlight(BuildContext context, Book book, Highlight h) {
  final note = TextEditingController(text: h.note);
  return showSheet(context, builder: (ctx) {
    final t = Tokens.of(ctx);
    return StatefulBuilder(builder: (ctx, setS) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(border: Border(left: BorderSide(color: highlightColor(h.color), width: 3))),
            child: Text(h.text, maxLines: 6, overflow: TextOverflow.ellipsis, style: TextStyle(height: 1.45, color: t.textPrimary)),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < highlightColors.length; i++)
              Semantics(
                button: true,
                selected: h.color == i,
                label: 'Highlight colour ${i + 1}',
                child: GestureDetector(
                  onTap: () {
                    haptic();
                    h.color = i;
                    Library.i.updateHighlight(h);
                    setS(() {});
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: highlightColors[i], shape: BoxShape.circle, border: h.color == i ? Border.all(color: t.accent, width: 2) : null),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 14),
          TextField(controller: note, maxLines: 3, decoration: const InputDecoration(hintText: 'Add a note…')),
          const SizedBox(height: 14),
          Row(children: [
            ToolButton(LucideIcons.trash2, tooltip: 'Delete highlight', onTap: () {
              Library.i.removeHighlight(h);
              Navigator.pop(ctx);
            }),
            const SizedBox(width: 8),
            ToolButton(LucideIcons.share, tooltip: 'Share card', onTap: () {
              Navigator.pop(ctx);
              shareHighlight(context, book, h);
            }),
            const SizedBox(width: 8),
            ToolButton(LucideIcons.bookmarkPlus, tooltip: 'Bookmark this passage', onTap: () {
              Library.i.addBookmark(book.id, h.block, h.text.length > 40 ? '${h.text.substring(0, 40)}…' : h.text, book.progress, excerpt: h.text);
              toast(ctx, 'Bookmarked');
            }),
            const Spacer(),
            PrimaryButton('Save', onTap: () {
              h.note = note.text.trim();
              Library.i.updateHighlight(h);
              Navigator.pop(ctx);
            }),
          ]),
        ]),
      );
    });
  });
}

// ======================= DEFINE =======================

Future<void> showDefine(BuildContext context, String word, {VoidCallback? onAskAi}) {
  return showSheet(context, builder: (ctx) => _DefineBody(word: word, onAskAi: onAskAi));
}

class _DefineBody extends StatefulWidget {
  const _DefineBody({required this.word, this.onAskAi});
  final String word;
  final VoidCallback? onAskAi;

  @override
  State<_DefineBody> createState() => _DefineBodyState();
}

class _DefineBodyState extends State<_DefineBody> {
  late final Future<DictEntry> _entry = Dictionary.lookup(widget.word);

  /// Definitions grouped by part of speech, in the order they arrived.
  static List<(String, List<Definition>)> _byPartOfSpeech(List<Definition> defs) {
    final out = <(String, List<Definition>)>[];
    for (final d in defs) {
      final pos = d.partOfSpeech.trim().isEmpty ? 'other' : d.partOfSpeech.trim();
      final at = out.indexWhere((g) => g.$1 == pos);
      if (at < 0) {
        out.add((pos, [d]));
      } else {
        out[at].$2.add(d);
      }
    }
    return out;
  }

  Widget _group(BuildContext context, String pos, List<Definition> defs) {
    final t = Tokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: ShapeDecoration(color: t.accentTint, shape: const StadiumBorder()),
          child: Text(cleanDictionaryText(pos), style: TextStyle(color: t.accentText, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < defs.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 24, child: Text('${i + 1}.', style: TextStyle(color: t.textSecondary, fontSize: 16))),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(cleanDictionaryText(defs[i].text), style: TextStyle(color: t.textPrimary, fontSize: 16, height: 1.45)),
                  if (defs[i].example != null && cleanDictionaryText(defs[i].example!).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('“${cleanDictionaryText(defs[i].example!)}”', style: TextStyle(color: t.textSecondary, fontStyle: FontStyle.italic)),
                    ),
                  if (defs[i].synonyms.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: _Caption('≈ ${defs[i].synonyms.join(', ')}', size: 13)),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return FutureBuilder<DictEntry>(
      future: _entry,
      builder: (ctx, snap) {
        final e = snap.data;
        final loading = snap.connectionState != ConnectionState.done;
        final free = e == null ? const <Definition>[] : e.definitions.where((d) => d.source != 'Wiktionary').toList();
        final wikt = e == null ? const <Definition>[] : e.definitions.where((d) => d.source == 'Wiktionary').toList();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(widget.word, style: TextStyle(color: t.textPrimary, fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -.4))),
              ToolButton(LucideIcons.volume2, tooltip: 'Pronounce', onTap: () => DeviceSpeech.instance.speak(widget.word, rate: Speech.rate)),
            ]),
            if (e != null && e.phonetic.isNotEmpty) Text(e.phonetic, style: TextStyle(color: t.textSecondary, fontSize: 15)),
            const SizedBox(height: 16),
            if (loading)
              const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(strokeWidth: 1.5)))
            else if (e == null || e.isEmpty)
              Text('No dictionary entry found. Try AI for an in-context meaning.', style: TextStyle(color: t.textSecondary, fontSize: 15))
            else ...[
              for (final (pos, defs) in _byPartOfSpeech(free)) _group(context, pos, defs),
              if (wikt.isNotEmpty)
                _Disclosure(
                  title: 'More from Wiktionary',
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    for (final (pos, defs) in _byPartOfSpeech(wikt)) _group(context, pos, defs),
                  ]),
                ),
              if (e.wiki != null) ...[
                const SizedBox(height: 6),
                Panel(
                  padding: const EdgeInsets.all(16),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (e.wikiImage != null) Padding(padding: const EdgeInsets.only(right: 12), child: NetImage(e.wikiImage!, width: 56, height: 56)),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const _Caption('Wikipedia'),
                        const SizedBox(height: 4),
                        Text(e.wiki!, maxLines: 6, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textPrimary, height: 1.4, fontSize: 14)),
                      ]),
                    ),
                  ]),
                ),
              ],
            ],
            if (widget.onAskAi != null) ...[
              const SizedBox(height: 14),
              PrimaryButton('Explain in context with AI', icon: LucideIcons.sparkles, expand: true, onTap: () {
                Navigator.pop(context);
                widget.onAskAi!();
              }),
            ],
          ]),
        );
      },
    );
  }
}
