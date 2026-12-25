import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/audiobook.dart';
import '../services/downloads.dart';
import '../services/free_audio.dart';
import 'book_info_screen.dart' show NetCover;
import 'player_screen.dart' show AudioCover;

abstract final class _Copy {
  static const emptyTitle = 'No audio yet';
  static const emptyBody = 'Import audiobooks from your device or browse thousands of free public-domain titles.';
  static const addFiles = 'Add audio files';
  static const browseFree = 'Browse free audiobooks';
  static const unknownAuthor = 'Unknown author';
  static const onShelf = 'On shelf';
  static const english = 'English';
  static const chapters = 'chapters';
  static const downloaded = 'Downloaded';
  static const streamingOnly = 'Streaming only';
  static const cancelDownload = 'Cancel download';
  static const rowCover = 52.0;
  static const discoverCover = 64.0;
  static const rowGap = 12.0;
  static const rowPaddingV = 10.0;
  static const statusSlot = 44.0;
}

/// Deduplicates free audiobooks from LibriVox and Internet Archive by normalized title.
List<FreeAudiobook> deduplicateFreeAudiobooks(List<FreeAudiobook> librivox, List<FreeAudiobook> archive) {
  final map = <String, FreeAudiobook>{};

  String normalize(String title) {
    return title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '').trim();
  }

  for (final book in [...librivox, ...archive]) {
    final key = normalize(book.title);
    if (key.isEmpty) continue;
    if (!map.containsKey(key)) {
      map[key] = book;
    } else {
      final existing = map[key]!;
      // Prefer the book that has a valid cover image
      final existingHasCover = existing.coverUrl != null && existing.coverUrl!.isNotEmpty;
      final newHasCover = book.coverUrl != null && book.coverUrl!.isNotEmpty;
      if (!existingHasCover && newHasCover) {
        map[key] = book;
      }
    }
  }

  return map.values.toList();
}

/// Formats total seconds into a clean human duration string (e.g. "6h 55m" or "45m").
String formatAudioDuration(int totalSeconds) {
  if (totalSeconds <= 0) return '0m';
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  if (h > 0) {
    return m > 0 ? '${h}h ${m}m' : '${h}h';
  }
  return '${m}m';
}

/// Formats progress subtitle string: e.g. "42% · 3h 10m left", "Finished", or "Not started · 4h 20m".
String formatAudioProgressSubtitle(Audiobook book) {
  final totalSecs = book.totalMs ~/ 1000;
  final elapsedSecs = book.elapsedMs ~/ 1000;
  final remainingSecs = (totalSecs - elapsedSecs).clamp(0, totalSecs);

  if (totalSecs == 0) return 'Audiobook';
  final percent = (book.progress * 100).round();
  if (percent >= 100) return 'Finished';
  if (percent <= 0) return 'Not started · ${formatAudioDuration(totalSecs)}';

  return '$percent% · ${formatAudioDuration(remainingSecs)} left';
}

/// Hairline divider between plain rows, inset from the text start.
class AudioRowDivider extends StatelessWidget {
  const AudioRowDivider({super.key, required this.indent});

  final double indent;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: SizedBox(height: 1, child: ColoredBox(color: t.line)),
    );
  }
}

/// Plain row for "My Audio": cover, title, author, progress with its status line, and a download-state icon.
class MyAudioRow extends StatelessWidget {
  const MyAudioRow({
    super.key,
    required this.book,
    required this.onTap,
    this.onLongPress,
    this.showDivider = true,
  });

  final Audiobook book;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Downloads.i,
      builder: (context, _) {
        final downloading = Downloads.i.progress.containsKey(book.id);
        final dlProgress = Downloads.i.progress[book.id] ?? 0.0;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: _Copy.rowPaddingV),
                child: Row(
                  children: [
                    SizedBox(
                      width: _Copy.rowCover,
                      height: _Copy.rowCover,
                      child: AudioCover(book, shadow: false, radius: Tokens.radiusControl),
                    ),
                    const SizedBox(width: _Copy.rowGap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.body(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            book.author.isNotEmpty ? book.author : _Copy.unknownAuthor,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.subhead(color: t.textSecondary),
                          ),
                          const SizedBox(height: 8),
                          LinearProgressX(progress: book.progress.clamp(0.0, 1.0), height: 3),
                          const SizedBox(height: 6),
                          Text(
                            formatAudioProgressSubtitle(book),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.footnote(color: t.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: _Copy.statusSlot,
                      height: _Copy.statusSlot,
                      child: Center(
                        child: downloading
                            ? _DownloadingStatus(bookId: book.id, progress: dlProgress)
                            : _DownloadStatusIcon(book: book),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showDivider) AudioRowDivider(indent: _Copy.rowCover + _Copy.rowGap),
          ],
        );
      },
    );
  }
}

class _DownloadingStatus extends StatelessWidget {
  const _DownloadingStatus({required this.bookId, required this.progress});

  final String bookId;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
            value: progress > 0 ? progress : null,
            strokeWidth: 2.5,
            color: t.accent,
          ),
        ),
        IconButton(
          tooltip: _Copy.cancelDownload,
          constraints: const BoxConstraints.tightFor(width: _Copy.statusSlot, height: _Copy.statusSlot),
          padding: EdgeInsets.zero,
          icon: Icon(LucideIcons.x, size: 14, color: t.textSecondary),
          onPressed: () => Downloads.i.cancel(bookId),
        ),
      ],
    );
  }
}

class _DownloadStatusIcon extends StatelessWidget {
  const _DownloadStatusIcon({required this.book});

  final Audiobook book;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    if (book.offline) {
      return Semantics(
        label: _Copy.downloaded,
        child: Icon(LucideIcons.cloudCheck, size: 20, color: t.accent),
      );
    }
    if (book.streaming) {
      return Semantics(
        label: _Copy.streamingOnly,
        child: Icon(LucideIcons.cloudDownload, size: 20, color: t.textSecondary),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Plain row in the Discover browse list (`Audio-Discover.png`).
class DiscoverRow extends StatelessWidget {
  const DiscoverRow({
    super.key,
    required this.book,
    this.isShelved = false,
    required this.onTap,
    this.showDivider = true,
  });

  final FreeAudiobook book;
  final bool isShelved;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final durationStr = formatAudioDuration(book.seconds);
    final chaptersStr = book.sections > 0 ? '${book.sections} ${_Copy.chapters}' : '';
    final langStr = book.language.isNotEmpty ? book.language : _Copy.english;
    final metaParts = [
      durationStr,
      if (chaptersStr.isNotEmpty) chaptersStr,
      langStr,
      if (isShelved) _Copy.onShelf,
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: _Copy.rowPaddingV),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(Tokens.radiusControl),
                  child: SizedBox(
                    width: _Copy.discoverCover,
                    height: _Copy.discoverCover,
                    child: NetCover(url: book.coverUrl, title: book.title, shadow: false),
                  ),
                ),
                const SizedBox(width: _Copy.rowGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.body(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        book.author.isNotEmpty ? book.author : _Copy.unknownAuthor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.subhead(color: t.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        metaParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.footnote(color: t.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(LucideIcons.chevronRight, size: 20, color: t.textTertiary),
              ],
            ),
          ),
        ),
        if (showDivider) AudioRowDivider(indent: _Copy.discoverCover + _Copy.rowGap),
      ],
    );
  }
}

/// Loading placeholder shaped like a Discover or My Audio row.
class AudioRowSkeleton extends StatelessWidget {
  const AudioRowSkeleton({super.key, this.cover = _Copy.discoverCover});

  final double cover;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: _Copy.rowPaddingV),
      child: Row(
        children: [
          Skeleton(width: cover, height: cover, radius: Tokens.radiusControl),
          const SizedBox(width: _Copy.rowGap),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Skeleton(width: 180, height: 16, radius: 6),
                SizedBox(height: 8),
                Skeleton(width: 120, height: 12, radius: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Empty state for "My Audio" (`Empty Audio.png`): headphones icon, copy and two actions. No mascot, no card box.
class EmptyAudioState extends StatelessWidget {
  const EmptyAudioState({
    super.key,
    required this.onAddFiles,
    required this.onBrowseFree,
  });

  final VoidCallback onAddFiles;
  final VoidCallback onBrowseFree;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.headphones, size: 48, color: t.accentText),
            const SizedBox(height: 16),
            Text(
              _Copy.emptyTitle,
              style: AppType.title2(color: t.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _Copy.emptyBody,
              style: AppType.body(color: t.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PrimaryButton(
                    _Copy.addFiles,
                    icon: LucideIcons.plus,
                    expand: true,
                    onTap: onAddFiles,
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    label: _Copy.browseFree,
                    icon: LucideIcons.sparkles,
                    onPressed: onBrowseFree,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
