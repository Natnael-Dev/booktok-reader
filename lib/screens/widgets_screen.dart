import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/settings.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../services/stat_widgets.dart';
import '../services/library.dart';
import '../services/audio.dart';
import '../services/podcasts.dart';

void openStatWidgets(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StatWidgetsScreen()));

/// Modern Home-screen widget designer with Dark, Light, and Blue presets.
class StatWidgetsScreen extends StatefulWidget {
  const StatWidgetsScreen({super.key});

  @override
  State<StatWidgetsScreen> createState() => _StatWidgetsScreenState();
}

class _StatWidgetsScreenState extends State<StatWidgetsScreen> {
  String _kind = 'all';
  late WidgetStyle _style = WidgetStyle.of(_kind);
  late String _preset = WidgetStyle.presetName(_style);

  void _onPresetChanged(String preset) {
    haptic();
    setState(() {
      _preset = preset;
      Settings.i.widgetPreset = preset;
      _style = WidgetStyle.preset(preset);
    });
    Settings.i.setWidgetStyle(_kind, _style.toJson());
    StatWidgets.i.schedule();
  }

  void _onKindChanged(String kind) {
    haptic();
    setState(() {
      _kind = kind;
      _style = WidgetStyle.of(kind);
      _preset = WidgetStyle.presetName(_style);
    });
  }

  @override
  void dispose() {
    StatWidgets.i.refresh();
    super.dispose();
  }

  Future<void> _add() async {
    final ok = await StatWidgets.i.pin(_kind);
    if (!mounted) return;
    toast(context, ok ? 'Confirm on your home screen' : 'Hold your home screen, tap Widgets, and find BookTok');
  }

  Widget _presetCard({
    required BuildContext context,
    required String id,
    required String name,
    required Color bg,
    required Color accent,
    required Color fg,
  }) {
    final isSelected = _preset == id;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onPresetChanged(id),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: Tokens.of(context).surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? Tokens.of(context).accent : Colors.transparent,
              width: isSelected ? 2.0 : 1.0,
            ),
          ),
          child: Column(
            children: [
              // Swatch preview box
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
                padding: const EdgeInsets.all(6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 16,
                      height: 4,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Container(
                      width: 24,
                      height: 6,
                      decoration: BoxDecoration(
                        color: fg.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final size = StatWidgets.defaultSize(_kind);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: t.surface,
              shape: BoxShape.circle,
              border: Border.all(color: t.line.withValues(alpha: 0.4)),
            ),
            child: IconButton(
              icon: const Icon(LucideIcons.arrowLeft, size: 18),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        title: AppTitle('Widgets'),
        centerTitle: false,
      ),
      body: ListenableBuilder(listenable: Listenable.merge([Library.i, AudioLibrary.i, Podcasts.i, Settings.i]),
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          // Primary Navigation: Scope Segmented Control
          Segmented<String>(
            values: const ['books', 'audio', 'podcasts', 'all'],
            labels: const ['Books', 'Audio', 'Podcasts', 'All'],
            value: _kind,
            onChanged: _onKindChanged,
          ),
          const SizedBox(height: 18),

          // Live Scaled Preview Container on soft wallpaper gradient
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2C3240), Color(0xFF1E222B)],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Center(
              child: LayoutBuilder(
                builder: (context, c) {
                  final scale = ((c.maxWidth - 24) / size.width).clamp(0.4, 1.0);
                  return CustomPaint(
                    size: size * scale.toDouble(),
                    painter: _ScaledPreview(
                      StatWidgetPainter(
                        kind: _kind,
                        data: WidgetData.current(),
                        style: _style,
                      ),
                      scale.toDouble(),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Primary Add Button (full-width text pill, no extra plus icon)
          PrimaryButton(
            'Add to home screen',
            expand: true,
            onTap: _add,
          ),
          const SizedBox(height: 28),

          // Style Section Header
          const Text(
            'Style',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),

          // Three Preset Tiles (Dark | Light | Blue)
          Row(
            children: [
              _presetCard(
                context: context,
                id: 'dark',
                name: 'Dark',
                bg: const Color(0xFF141416),
                accent: const Color(0xFF2D6BFF),
                fg: Colors.white,
              ),
              const SizedBox(width: 10),
              _presetCard(
                context: context,
                id: 'light',
                name: 'Light',
                bg: const Color(0xFFF2EFE8),
                accent: const Color(0xFF2D6BFF),
                fg: Colors.black,
              ),
              const SizedBox(width: 10),
              _presetCard(
                context: context,
                id: 'blue',
                name: 'Blue',
                bg: const Color(0xFF0D1B3E),
                accent: const Color(0xFF5B8DFF),
                fg: Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Short helper text
          Text(
            'Numbers refresh when you use the app.',
            style: TextStyle(color: t.muted, fontSize: 13, height: 1.4),
          ),
        ],
      )),
    );
  }
}

class _ScaledPreview extends CustomPainter {
  _ScaledPreview(this.inner, this.scale);
  final StatWidgetPainter inner;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(scale);
    inner.paint(canvas, size / scale);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScaledPreview old) =>
      old.inner.style != inner.style ||
      old.inner.kind != inner.kind ||
      old.inner.data != inner.data ||
      old.scale != scale;
}
