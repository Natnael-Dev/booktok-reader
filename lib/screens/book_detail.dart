import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/book.dart';
import '../services/ai.dart';
import '../services/library.dart';
import '../widgets/book_info_widgets.dart';
import '../widgets/book_sheets.dart';
import 'ai_sheets.dart';
import 'library_screen.dart';
import 'media_card.dart';

class BookDetail extends StatelessWidget {
  const BookDetail({super.key, required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return Scaffold(
      backgroundColor: t.bg,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: BookGlassIconButton(
          icon: LucideIcons.arrowLeft,
          tooltip: 'Back',
          onTap: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: BookGlassIconButton(
              icon: LucideIcons.share2,
              tooltip: 'Share card',
              onTap: () => showMediaCard(context, ShareItem.book(book)),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Library.i,
        builder: (context, _) {
          final lib = Library.i;
          final sessions = lib.sessions.where((s) => s.bookId == book.id).toList();
          final secs = sessions.fold(0, (a, s) => a + s.seconds);
          final words = sessions.fold(0, (a, s) => a + s.words);
          final wpm = secs > 60 ? (words / (secs / 60)).round() : 0;
          final left = (book.wordCount * (1 - book.progress) / (wpm > 50 ? wpm : 230) * 60).round();
          final hls = lib.highlightsFor(book.id);

          final pills = [
            book.formatLabel,
            book.status.name.capitalize(),
            if (book.year.isNotEmpty) book.year,
            if (book.pageCount > 0) '${book.pageCount} pages',
            if (book.fileSize > 0) '${(book.fileSize / 1048576).toStringAsFixed(1)} MB',
          ];

          return ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              BookHeroArtwork(
                title: book.title,
                author: book.author,
                coverPath: book.coverPath,
                book: book,
              ),

              BookMetadataPills(pills: pills),

              BookActionBar(
                primaryLabel: book.progress > 0
                    ? 'Resume · ${(book.progress * 100).round()}%'
                    : 'Read now',
                primaryIcon: LucideIcons.bookOpen,
                onPrimaryTap: () => openBook(context, book),
                onAskAiTap: () => _askAbout(context),
                onNotesTap: () => showBookNotesSheet(
                  context,
                  title: book.title,
                  initialNotes: book.notes,
                  onSave: (notes) {
                    book.notes = notes;
                    Library.i.touch(book);
                  },
                ),
                onMoreTap: () => showBookMoreSheet(
                  context,
                  book: book,
                  onDeleted: () => Navigator.of(context).maybePop(),
                ),
              ),

              BookAbstractSection(description: book.description),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  'Reading activity',
                  style: AppType.title2(color: t.textPrimary).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: BookSurfaceCard(
                  padding: const EdgeInsets.all(12),
                  child: GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.35,
                    children: [
                      _Stat('Time', fmtDuration(secs)),
                      _Stat('Sessions', '${sessions.length}'),
                      _Stat('WPM', wpm > 0 ? '$wpm' : '—'),
                      _Stat('Left', secs == 0 && book.progress == 0 ? '—' : fmtDuration(left)),
                      _Stat('Words', '$words'),
                      _Stat('Highlights', '${hls.length}'),
                    ],
                  ),
                ),
              ),

              if (book.subjects.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Text(
                    'Topics',
                    style: AppType.title2(color: t.textPrimary).copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in book.subjects)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: t.raised,
                            borderRadius: BorderRadius.circular(Tokens.radiusPill),
                          ),
                          child: Text(s, style: TextStyle(color: t.textSecondary, fontSize: 13)),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _askAbout(BuildContext context) async {
    if (!await ensureAi(context)) return;
    final doc = await Library.i.doc(book);
    if (!context.mounted) return;
    showAiStream(context, title: 'About this book', subtitle: book.title, make: () => Ai.aboutBook(book, doc: doc), book: book);
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.k, this.v);
  final String k;
  final String v;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: TextStyle(color: t.textSecondary, fontSize: 12)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            v,
            style: TextStyle(color: t.textPrimary, fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

extension on String {
  String capitalize() => isEmpty ? '' : '${this[0].toUpperCase()}${substring(1)}';
}
