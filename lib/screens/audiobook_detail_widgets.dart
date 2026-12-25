import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../models/audiobook.dart';

/// Shared centered artwork and fading backdrop for saved and catalogue audio.
class AudioDetailHero extends StatelessWidget {
  const AudioDetailHero({super.key, required this.cover, required this.title,
    required this.author, required this.facts});
  final Widget cover;
  final String title, author, facts;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Stack(children: [
      Positioned.fill(child: ExcludeSemantics(child: ClipRect(child: Opacity(
        opacity: .35,
        child: ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: 40, sigmaY: 40), child: cover),
      )))),
      Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [t.bg.withValues(alpha: .1), t.bg], stops: const [0, .55],
      )))),
      Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 20), child: Column(children: [
        SizedBox(width: 180, height: 180, child: ClipRRect(borderRadius: BorderRadius.circular(12), child: cover)),
        const SizedBox(height: 20),
        Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: t.textPrimary)),
        if (author.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(author, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: t.textSecondary)),
        ],
        const SizedBox(height: 10),
        Text(facts, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: t.textSecondary)),
      ])),
    ]);
  }
}

enum ChapterDownloadState {
  none,
  notDownloaded,
  downloading,
  downloaded,
}

ChapterDownloadState resolveTrackDownloadState(AudioTrack track, double? progress) {
  if (!track.remote && track.url == null) return ChapterDownloadState.none;
  if (track.downloaded) return ChapterDownloadState.downloaded;
  if (progress != null && progress >= 0) return ChapterDownloadState.downloading;
  return ChapterDownloadState.notDownloaded;
}

class TonalAudioCover extends StatelessWidget {
  const TonalAudioCover({super.key, required this.title, this.size = 140});
  final String title;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: t.raised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.line),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.headphones, size: size * 0.28, color: t.accent),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: size * 0.085,
                  fontWeight: FontWeight.w600,
                  color: t.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChapterListTile extends StatelessWidget {
  const ChapterListTile({
    super.key,
    required this.track,
    required this.index,
    required this.isCurrent,
    required this.isPlaying,
    required this.onTap,
    this.progress,
    this.onDownload,
    this.onCancel,
    this.onDelete,
  });

  final AudioTrack track;
  final int index;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback onTap;
  final double? progress;
  final VoidCallback? onDownload;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final state = resolveTrackDownloadState(track, progress);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: isCurrent ? t.accent.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              child: isCurrent && isPlaying
                  ? Icon(LucideIcons.volume2, size: 18, color: t.accent)
                  : Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isCurrent ? t.accent : t.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title.isEmpty ? 'Chapter ${index + 1}' : track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                      color: isCurrent ? t.accent : t.textPrimary,
                    ),
                  ),
                  if (track.ms > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        fmtDuration(track.ms ~/ 1000),
                        style: TextStyle(fontSize: 11, color: t.muted),
                      ),
                    ),
                ],
              ),
            ),
            if (state == ChapterDownloadState.downloading)
              SizedBox(
                width: 24,
                height: 24,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: const Icon(LucideIcons.x, size: 16),
                  onPressed: onCancel,
                ),
              )
            else if (state == ChapterDownloadState.downloaded)
              IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(LucideIcons.check, size: 16, color: t.accent),
                onPressed: () {
                  if (isCurrent && isPlaying) {
                    toast(context, 'Pause this chapter first');
                  } else {
                    onDelete?.call();
                  }
                },
              )
            else if (state == ChapterDownloadState.notDownloaded)
              IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(LucideIcons.download, size: 16),
                onPressed: onDownload,
              ),
          ],
        ),
      ),
    );
  }
}
