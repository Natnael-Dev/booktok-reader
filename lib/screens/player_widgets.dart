import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import '../core/ui.dart';

/// Formats duration into H:MM:SS or M:SS clock string.
String fmtClock(Duration d) {
  final s = d.inSeconds.abs();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  return h > 0 ? '$h:${pad(m)}:${pad(sec)}' : '$m:${pad(sec)}';
}

/// In-memory cache for extracted dominant artwork colors.
class DominantColorService {
  DominantColorService._();
  static final Map<String, Color> _cache = {};

  static Color getCached(String key, Color fallback) {
    return _cache[key] ?? fallback;
  }

  static void setCached(String key, Color color) {
    _cache[key] = color;
  }

  static void clear() {
    _cache.clear();
  }
}

/// Skip button with embedded rotation arrow and numeral (e.g. 10s back, 30s forward).
class PlayerSkipButton extends StatelessWidget {
  const PlayerSkipButton({
    super.key,
    required this.seconds,
    required this.onPressed,
    this.size = 48,
  });

  final int seconds;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final isForward = seconds > 0;
    final label = seconds.abs().toString();

    return Semantics(
      button: true, label: '${isForward ? 'Forward' : 'Back'} $label seconds',
      child: InkWell(
      onTap: () {
        haptic(true);
        onPressed();
      },
      borderRadius: BorderRadius.circular(size / 2),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: t.surface.withValues(alpha: 0.35),
          shape: BoxShape.circle,
          border: Border.all(color: t.line.withValues(alpha: 0.3)),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              isForward ? LucideIcons.rotateCw : LucideIcons.rotateCcw,
              size: size * 0.62,
              color: t.textPrimary,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: size * 0.22,
                  fontWeight: FontWeight.w800,
                  color: t.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }
}

/// Dual progress display: primary chapter scrubber with elapsed/remaining clock labels,
/// and secondary subtle overall book completion indicator.
class PlayerDualProgress extends StatelessWidget {
  const PlayerDualProgress({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
    this.bookProgress,
    this.totalRemaining,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;
  final double? bookProgress;
  final Duration? totalRemaining;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final durMs = duration.inMilliseconds;
    final posMs = position.inMilliseconds;
    final frac = durMs > 0 ? (posMs / durMs).clamp(0.0, 1.0) : 0.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Slider(
          value: frac,
          activeColor: t.accent,
          inactiveColor: t.line,
          onChanged: durMs > 0
              ? (v) => onSeek(Duration(milliseconds: (v * durMs).round()))
              : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16, runSpacing: 8,
            children: [
              Text(
                fmtClock(position),
                style: TextStyle(fontSize: 12, color: t.muted, fontWeight: FontWeight.w500),
              ),
              if (totalRemaining != null)
                Text(
                  'Book left: ${fmtClock(totalRemaining!)}',
                  style: TextStyle(fontSize: 11, color: t.muted.withValues(alpha: 0.7)),
                ),
              Text(
                durMs > 0 ? '-${fmtClock(duration - position)}' : '--:--',
                style: TextStyle(fontSize: 12, color: t.muted, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
        if (bookProgress != null && bookProgress! > 0) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: bookProgress!.clamp(0.0, 1.0),
                      minHeight: 3,
                      backgroundColor: t.line.withValues(alpha: 0.4),
                      valueColor: AlwaysStoppedAnimation<Color>(t.accent.withValues(alpha: 0.7)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(bookProgress! * 100).toInt()}% total',
                  style: TextStyle(fontSize: 10, color: t.muted, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Action sheet for player playback speed.
class PlayerSpeedSheet extends StatefulWidget {
  const PlayerSpeedSheet({
    super.key,
    required this.currentSpeed,
    required this.onSpeedChanged,
  });

  final double currentSpeed;
  final ValueChanged<double> onSpeedChanged;

  @override
  State<PlayerSpeedSheet> createState() => _PlayerSpeedSheetState();
}

class _PlayerSpeedSheetState extends State<PlayerSpeedSheet> {
  late double _speed;

  @override
  void initState() {
    super.initState();
    _speed = widget.currentSpeed;
  }

  static const List<double> _presets = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Playback speed',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: t.textPrimary),
                ),
                Text(
                  '${_speed.toStringAsFixed(2)}×',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: t.accent),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((preset) {
                final isSelected = (_speed - preset).abs() < 0.05;
                return ChoiceChip(
                  label: Text('${preset.toStringAsFixed(preset == preset.roundToDouble() ? 0 : 2)}×'),
                  selected: isSelected,
                  selectedColor: t.accent,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() => _speed = preset);
                      widget.onSpeedChanged(preset);
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Slider(
              value: _speed.clamp(0.5, 3.0),
              min: 0.5,
              max: 3.0,
              divisions: 25,
              activeColor: t.accent,
              onChanged: (v) {
                setState(() => _speed = (v * 10).round() / 10);
                widget.onSpeedChanged(_speed);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Action sheet for sleep timer.
class PlayerSleepSheet extends StatelessWidget {
  const PlayerSleepSheet({
    super.key,
    required this.activeMinutes,
    required this.atTrackEnd,
    required this.onSelectDuration,
    required this.onSelectTrackEnd,
    required this.onCancel,
  });

  final int? activeMinutes;
  final bool atTrackEnd;
  final ValueChanged<int> onSelectDuration;
  final VoidCallback onSelectTrackEnd;
  final VoidCallback onCancel;

  static const List<int> _durations = [5, 10, 15, 30, 45, 60];

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Sleep timer',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: t.textPrimary),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._durations.map((m) {
                  final isSelected = activeMinutes == m;
                  return ChoiceChip(
                    label: Text('${m}m'),
                    selected: isSelected,
                    selectedColor: t.accent,
                    onSelected: (_) => onSelectDuration(m),
                  );
                }),
                ChoiceChip(
                  label: const Text('End of chapter'),
                  selected: atTrackEnd,
                  selectedColor: t.accent,
                  onSelected: (_) => onSelectTrackEnd(),
                ),
                ChoiceChip(
                  label: const Text('Off'),
                  selected: activeMinutes == null && !atTrackEnd,
                  onSelected: (_) => onCancel(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
