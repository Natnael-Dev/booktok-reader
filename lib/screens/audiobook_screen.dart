import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import '../models/audiobook.dart';
import '../services/audio.dart';
import '../services/downloads.dart';
import '../services/library.dart';
import 'audiobook_detail_widgets.dart';
import 'marks.dart';
import 'media_card.dart';
import 'player_screen.dart';

void openAudiobook(BuildContext context, Audiobook b) => Navigator.of(context).push(
  MaterialPageRoute(builder: (_) => AudiobookScreen(book: b)));

class AudiobookScreen extends StatelessWidget {
  const AudiobookScreen({super.key, required this.book});
  final Audiobook book;

  Future<void> _seekTo(AudioNote n) async {
    if (Player.i.book?.id != book.id) await Player.i.open(book);
    await Player.i.goTo(n.track, n.ms);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final b = book;
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: const Text('Audiobook'), actions: [
        IconButton(tooltip: 'Share card', onPressed: () => showMediaCard(context, ShareItem.audiobook(b)), icon: const Icon(LucideIcons.share2)),
        IconButton(tooltip: 'More', onPressed: () => showAudiobookActions(context, b, fromPlayer: true), icon: const Icon(LucideIcons.ellipsis)),
      ]),
      body: ListenableBuilder(
        listenable: Listenable.merge([AudioLibrary.i, Downloads.i, Player.i, Library.i]),
        builder: (context, _) {
          final current = Player.i.book?.id == b.id;
          final text = AudioLibrary.i.bookFor(b);
          final dl = Downloads.i.progress[b.id];
          return ListView(padding: const EdgeInsets.only(bottom: 40), children: [
            AudioDetailHero(cover: AudioCover(b), title: b.title, author: b.author,
              facts: [if (b.timed) fmtDuration(b.totalMs ~/ 1000), '${b.tracks.length} chapters',
                if (b.narrator.isNotEmpty) 'Read by ${b.narrator}',
                if (b.year.isNotEmpty) b.year].join(' · ')),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              PrimaryButton(current && Player.i.playing ? 'Now playing' : b.finished ? 'Listen again' :
                b.progress > 0 ? 'Resume · Chapter ${b.trackIndex + 1}' : 'Play',
                icon: LucideIcons.play, expand: true, onTap: b.tracks.isEmpty ? null : () => playAudiobook(context, b)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (b.downloadable || b.offline || dl != null) SecondaryButton(
                  label: dl != null ? 'Cancel download' : b.offline ? 'Remove download' : 'Download',
                  icon: dl != null ? LucideIcons.x : b.offline ? LucideIcons.checkCheck : LucideIcons.download,
                  onPressed: () async {
                    if (dl != null) { Downloads.i.cancel(b.id); return; }
                    if (b.offline) {
                      if (current && Player.i.playing) { toast(context, 'Pause this audiobook first'); return; }
                      await AudioLibrary.i.removeDownload(b);
                    } else {
                      final ok = await AudioLibrary.i.download(b);
                      if (context.mounted && !ok && !Downloads.i.cancelled(b.id)) toast(context, 'Download stopped. Tap again to resume.');
                    }
                  }),
                SecondaryButton(label: 'Notes', icon: LucideIcons.penLine,
                  onPressed: () => showNotes(context, title: b.title, mark: b.mark,
                    changed: () => AudioLibrary.i.touch(b), here: () => (track: b.trackIndex, ms: b.positionMs),
                    onSeek: _seekTo)),
                if (text != null) SecondaryButton(label: 'Read along', icon: LucideIcons.bookOpen,
                  onPressed: () => readAlong(context, b, text)),
              ]),
              if (dl != null) Padding(padding: const EdgeInsets.only(top: 10),
                child: LinearProgressIndicator(value: dl < 0 ? null : dl)),
              if (b.description.isNotEmpty) ...[
                const SectionHeader('', 'About', padding: EdgeInsets.only(top: 28, bottom: 10)),
                CollapsibleText(b.description, lines: 4, style: TextStyle(fontSize: 15, color: t.textSecondary)),
              ],
              SectionHeader('', 'Chapters · ${b.tracks.length}', padding: const EdgeInsets.only(top: 28, bottom: 8)),
              for (var i = 0; i < b.tracks.length; i++) ...[
                Row(children: [
                  SizedBox(width: 28, child: Text('${i + 1}', style: TextStyle(color: t.textSecondary))),
                  Expanded(child: Text(b.tracks[i].title.isEmpty ? 'Chapter ${i + 1}' : b.tracks[i].title,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600,
                      color: current && i == b.trackIndex ? t.accentText : t.textPrimary))),
                  if (b.tracks[i].ms > 0) Text(fmtDuration(b.tracks[i].ms ~/ 1000), style: TextStyle(fontSize: 13, color: t.textSecondary)),
                  IconButton(tooltip: 'Play chapter ${i + 1}', icon: const Icon(LucideIcons.play),
                    onPressed: () => playAudiobook(context, b, track: i)),
                  ChapterDownload(book: b, index: i),
                ]),
                if (i < b.tracks.length - 1) Divider(color: t.line, indent: 28),
              ],
            ])),
          ]);
        },
      ),
    );
  }
}
