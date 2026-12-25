import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/book.dart';
import '../models/doc.dart';

/// Scrubber line under the progress slider, e.g. "Chapter 1 · 0.3% · 20h 6m left".
/// Empty parts are dropped so a book without chapters still reads cleanly.
String readerScrubberLine({String chapter = '', required String percent, String timeLeft = ''}) =>
    [chapter, percent, timeLeft].where((p) => p.isNotEmpty).join(' · ');

/// Top bar for the reader: glass strip with bare icons. Shows on a centre tap.
class ReaderTopBar extends StatelessWidget {
  const ReaderTopBar({
    super.key,
    required this.title,
    required this.chapterTitle,
    required this.onBack,
    required this.onSearch,
    required this.onContents,
    required this.onBookmark,
    required this.isBookmarked,
    required this.aiButton,
  });

  final String title;
  final String chapterTitle;
  final VoidCallback onBack;
  final VoidCallback onSearch;
  final VoidCallback onContents;
  final VoidCallback onBookmark;
  final bool isBookmarked;

  /// The AI entry point (a popup menu supplied by the screen, icon in accentText).
  final Widget aiButton;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final topPad = MediaQuery.paddingOf(context).top;

    return GlassFloat(
      radius: 0,
      padding: EdgeInsets.fromLTRB(8, topPad + 4, 8, 6),
      child: Row(
        children: [
          _bareIcon(LucideIcons.arrowLeft, 'Back', onBack, t.textPrimary),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.subhead(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600),
                ),
                if (chapterTitle.isNotEmpty)
                  Text(
                    chapterTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.caption(color: t.textSecondary),
                  ),
              ],
            ),
          ),
          _bareIcon(LucideIcons.search, 'Search in book', onSearch, t.textPrimary),
          _bareIcon(LucideIcons.list, 'Contents', onContents, t.textPrimary),
          IconButton(
            tooltip: isBookmarked ? 'Remove bookmark' : 'Add bookmark',
            onPressed: () {
              haptic(true);
              onBookmark();
            },
            icon: AnimatedSwitcher(
              duration: AppMotion.press,
              child: Icon(
                isBookmarked ? LucideIcons.bookmarkCheck : LucideIcons.bookmark,
                key: ValueKey(isBookmarked),
                size: 24,
                color: isBookmarked ? t.accentText : t.textPrimary,
              ),
            ),
          ),
          aiButton,
        ],
      ),
    );
  }

  Widget _bareIcon(IconData icon, String label, VoidCallback onTap, Color color) => IconButton(
        tooltip: label,
        onPressed: () {
          haptic(true);
          onTap();
        },
        icon: Icon(icon, size: 24, color: color),
      );
}

/// Bottom controls: a scrubber line above a floating glass capsule of five labelled controls.
class ReaderBottomPanel extends StatelessWidget {
  const ReaderBottomPanel({
    super.key,
    required this.progress,
    required this.scrubberLabel,
    this.showScrubber = true,
    required this.onProgressChanged,
    required this.onProgressChangeEnd,
    required this.onTypeSheet,
    required this.onAppearanceSheet,
    required this.onListenSheet,
    required this.onAutoScroll,
    required this.onMoreSheet,
    required this.autoScrollActive,
    required this.listenActive,
  });

  final double progress;
  final String scrubberLabel;
  final bool showScrubber;
  final ValueChanged<double> onProgressChanged;
  final ValueChanged<double> onProgressChangeEnd;
  final VoidCallback onTypeSheet;
  final VoidCallback onAppearanceSheet;
  final VoidCallback onListenSheet;
  final VoidCallback onAutoScroll;
  final VoidCallback onMoreSheet;
  final bool autoScrollActive;
  final bool listenActive;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showScrubber)
          Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                  activeTrackColor: t.accent,
                  inactiveTrackColor: t.line,
                  thumbColor: t.textPrimary,
                  overlayColor: t.accent.withValues(alpha: 0.15),
                ),
                child: Slider(
                  value: progress.clamp(0.0, 1.0),
                  onChanged: onProgressChanged,
                  onChangeEnd: onProgressChangeEnd,
                ),
              ),
              Text(
                scrubberLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.subhead(color: t.textSecondary),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(24, 8, 24, math.max(16, bottom)),
          child: GlassFloat(
            radius: 28,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  _control(context, LucideIcons.type, 'Type', onTypeSheet),
                  _control(context, LucideIcons.palette, 'Appearance', onAppearanceSheet),
                  _control(context, LucideIcons.headphones, 'Listen', onListenSheet, active: listenActive),
                  _control(context, LucideIcons.chevronsDown, 'Auto', onAutoScroll, active: autoScrollActive),
                  _control(context, LucideIcons.moreHorizontal, 'More', onMoreSheet),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _control(BuildContext context, IconData icon, String label, VoidCallback onTap, {bool active = false}) {
    final t = Tokens.of(context);
    final color = active ? t.accentText : t.textPrimary;

    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            haptic(true);
            onTap();
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dual-segment dim footer line shown in Focus mode when HUD is hidden.
class ReaderFooterLine extends StatelessWidget {
  const ReaderFooterLine({
    super.key,
    required this.book,
    required this.doc,
    required this.currentBlock,
    required this.progress,
    required this.showClock,
    this.chapter = '',
    this.timeLeft = '',
  });

  final Book book;
  final ParsedDoc? doc;
  final int currentBlock;
  final double progress;
  final bool showClock;
  final String chapter;
  final String timeLeft;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final botPad = MediaQuery.of(context).padding.bottom;

    // Real PDF page calculation (resolves CRIT-01)
    final String progressText;
    if (book.format == BookFormat.pdf) {
      final int pageNumber = (doc == null || doc!.blocks.isEmpty)
          ? (book.position + 1)
          : ((doc!.blocks[currentBlock.clamp(0, doc!.blocks.length - 1)].page ?? 0) + 1);
      final pageCount = (doc?.pageCount ?? 0) > 0 ? doc!.pageCount : 1;
      progressText = 'p. $pageNumber / $pageCount';
    } else {
      progressText = '${(progress * 100).toStringAsFixed(1)}%';
    }

    final now = DateTime.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return Positioned(
      left: 0,
      right: 0,
      bottom: botPad + 4,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          height: 24,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left: "Chapter · % · time left" (PDF shows the real page instead of %)
              Flexible(
                child: Text(
                  readerScrubberLine(chapter: chapter, percent: progressText, timeLeft: timeLeft),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: t.textSecondary.withValues(alpha: 0.45),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Right: clock (optional)
              if (showClock)
                Text(
                  timeStr,
                  style: AppType.tabular(
                    fontSize: 12,
                    color: t.textSecondary.withValues(alpha: 0.45),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating glass read-aloud pill shown above the bottom controls while TTS runs.
class ReaderTtsPill extends StatelessWidget {
  const ReaderTtsPill({
    super.key,
    required this.playing,
    required this.speed,
    required this.onPlayPause,
    required this.onSpeed,
    required this.onStop,
  });

  final bool playing;
  final double speed;
  final VoidCallback onPlayPause;
  final VoidCallback onSpeed;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return GlassFloat(
      radius: 28,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: playing ? 'Pause' : 'Play',
            icon: Icon(playing ? LucideIcons.pause : LucideIcons.play, size: 22, color: t.accentText),
            onPressed: () {
              haptic(true);
              onPlayPause();
            },
          ),
          TextButton(
            onPressed: () {
              haptic(true);
              onSpeed();
            },
            child: Text(
              '${speed.toStringAsFixed(1)}x',
              style: AppType.tabular(fontSize: 13, fontWeight: FontWeight.w600, color: t.textPrimary),
            ),
          ),
          IconButton(
            tooltip: 'Stop reading aloud',
            icon: Icon(LucideIcons.x, size: 20, color: t.textSecondary),
            onPressed: () {
              haptic(true);
              onStop();
            },
          ),
        ],
      ),
    );
  }
}

/// Quiet glass banner shown once per day when the daily goal is reached.
class ReaderGoalBanner extends StatelessWidget {
  const ReaderGoalBanner({super.key, required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onDismiss,
      child: GlassFloat(
        radius: 28,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.circleCheck, size: 20, color: t.accentText),
            const SizedBox(width: 8),
            Text(
              'Daily goal reached',
              style: AppType.subhead(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
