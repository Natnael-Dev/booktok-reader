import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/book.dart';
import '../models/audiobook.dart';
import '../services/ai.dart';
import '../services/library.dart';
import '../services/metadata.dart';
import '../widgets/book_info_widgets.dart';
import '../widgets/book_sheets.dart';
import 'ai_sheets.dart';
import 'library_screen.dart';
import 'marks.dart';
import 'media_card.dart';

export '../widgets/book_info_widgets.dart' show NetCover;

/// Keys of books being downloaded, shared by Discover and the info page.
final downloadingBooks = ValueNotifier<Set<String>>(const {});

/// Downloads a free EPUB into the library.
Future<Book?> downloadFreeBook(BuildContext context, BookInfo b) async {
  if (b.downloadUrl == null || downloadingBooks.value.contains(b.key)) return null;
  downloadingBooks.value = {...downloadingBooks.value, b.key};
  try {
    final bytes = await Metadata.download(b.downloadUrl!);
    if (bytes == null) throw 'Download failed';
    final dir = await getTemporaryDirectory();
    final f = File(p.join(dir.path, '${b.key.replaceAll(':', '_')}.epub'));
    await f.writeAsBytes(bytes);
    final book = await Library.i.importFile(f.path, displayName: '${b.title}.epub');
    book.sourceKey = b.key;
    // What you already said about it comes along.
    final mark = Library.i.savedOr(savedFrom(b));
    if (book.rating == 0) book.rating = mark.mark.rating;
    if (mark.mark.favorite) book.favorite = true;
    if (mark.folderIds.isNotEmpty) book.folderIds = {...book.folderIds, ...mark.folderIds}.toList();
    Library.i.touch(book);
    if (b.coverUrl != null && book.coverPath == null) {
      await Library.i.enrich(book, onlyMissing: true, choice: BookInfo(title: book.title, author: b.author, coverUrl: b.coverUrl, subjects: b.subjects, description: b.description));
    }
    if (context.mounted) toast(context, 'Added to library');
    return book;
  } catch (e) {
    if (context.mounted) toast(context, '$e');
    return null;
  } finally {
    downloadingBooks.value = {...downloadingBooks.value}..remove(b.key);
  }
}

/// The More sheet for a catalogue book: rating, favourite, collections, the
/// library save toggle, notes (via the marks bar) and the share card.
/// [canSave] is set on the book page; the saved list passes its own entries
/// and leaves it off.
Future<void> showBookMarks(BuildContext context, BookInfo b, {bool canSave = false}) {
  return showSheet(context, builder: (ctx) {
    return ListenableBuilder(
      listenable: Library.i,
      builder: (ctx, _) {
        final t = Tokens.of(ctx);
        final s = Library.i.savedOr(savedFrom(b));
        final isSaved = Library.i.isSaved(b.key);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      b.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.title2(color: t.textPrimary).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: Icon(LucideIcons.x, size: 20, color: t.textPrimary),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              MarksBar(
                mark: s.mark,
                title: b.title,
                changed: () => Library.i.savedChanged(s),
                folders: () => s.folderIds,
                onFolder: (id) => Library.i.toggleSavedFolder(s, id),
              ),
              if (canSave) ...[
                const SizedBox(height: 8),
                Divider(height: 1, thickness: 1, color: t.line),
                ListTile(
                  minTileHeight: 56,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isSaved ? LucideIcons.bookmarkCheck : LucideIcons.bookmarkPlus,
                    size: 20,
                    color: isSaved ? t.accentText : t.textPrimary,
                  ),
                  title: Text(
                    isSaved ? 'Saved to your list' : 'Save to your list',
                    style: TextStyle(color: t.textPrimary, fontSize: 16),
                  ),
                  onTap: () {
                    haptic();
                    Library.i.toggleSaved(s);
                  },
                ),
              ],
              const SizedBox(height: 12),
              PrimaryButton(
                'Share card',
                ghost: true,
                icon: LucideIcons.share2,
                expand: true,
                onTap: () {
                  Navigator.pop(ctx);
                  showMediaCard(context, ShareItem.catalogue(b, s.mark));
                },
              ),
            ],
          ),
        );
      },
    );
  });
}

void openBookInfo(BuildContext context, BookInfo b) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookInfoScreen(info: b)));

SavedBook savedFrom(BookInfo b) => SavedBook(
      key: b.key,
      title: b.title,
      author: b.author,
      coverUrl: b.coverUrl,
      year: b.year,
      downloadUrl: b.downloadUrl,
      source: b.source,
    );

BookInfo infoFrom(SavedBook s) => BookInfo(
      title: s.title,
      author: s.author,
      coverUrl: s.coverUrl,
      year: s.year,
      key: s.key,
      downloadUrl: s.downloadUrl,
      source: s.source,
    );

/// Full-screen details for a catalogue or Gutenberg result.
class BookInfoScreen extends StatefulWidget {
  const BookInfoScreen({super.key, required this.info});
  final BookInfo info;

  @override
  State<BookInfoScreen> createState() => _BookInfoScreenState();
}

class _BookInfoScreenState extends State<BookInfoScreen> {
  BookInfo get _b => widget.info;
  late final Future<BookInfo?> _more = _fetchMore().then((m) => _found = m);

  /// What [_more] turned up, once it has, for the share card.
  BookInfo? _found;

  /// Fills in what the search result left out: description, publisher, pages.
  Future<BookInfo?> _fetchMore() async {
    if (_b.source == 'Open Library' && _b.description.isEmpty) {
      final d = await Metadata.openLibraryDescription(_b.key);
      if (d.isNotEmpty) return BookInfo(title: _b.title, description: d);
    }
    return Metadata.best(_b.title, _b.author.split(',').first.trim(), isbn: _b.isbn);
  }

  String? get _webUrl => _b.webUrl;

  Book? get _owned => Library.i.copyOf(_b);

  Future<void> _handlePrimaryAction(BuildContext context) async {
    final owned = _owned;
    if (owned != null) {
      openBook(context, owned);
      return;
    }
    if (_b.downloadUrl != null) {
      final imported = await downloadFreeBook(context, _b);
      if (imported != null && context.mounted) {
        openBook(context, imported);
      }
    } else if (_webUrl != null) {
      await launchUrlString(_webUrl!, mode: LaunchMode.externalApplication);
    } else {
      toast(context, 'This edition is catalogue only');
    }
  }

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
            padding: const EdgeInsets.only(right: 4),
            child: BookGlassIconButton(
              icon: LucideIcons.share2,
              tooltip: 'Share card',
              onTap: () => showMediaCard(
                context,
                ShareItem.catalogue(_b, Library.i.savedOr(savedFrom(_b)).mark, more: _found),
              ),
            ),
          ),
          if (_webUrl != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: BookGlassIconButton(
                icon: LucideIcons.externalLink,
                tooltip: 'Open in browser',
                onTap: () => launchUrlString(_webUrl!, mode: LaunchMode.externalApplication),
              ),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([Library.i, downloadingBooks]),
        builder: (context, _) => FutureBuilder<BookInfo?>(
          future: _more,
          builder: (context, snap) {
            final more = snap.data;
            String pick(String a, String? b) => a.isNotEmpty ? a : (b ?? '');
            final desc = pick(_b.description, more?.description);
            final publisher = pick(_b.publisher, more?.publisher);
            final year = pick(_b.year, more?.year);
            final isbn = pick(_b.isbn, more?.isbn);
            final pages = _b.pageCount > 0 ? _b.pageCount : (more?.pageCount ?? 0);
            final subjects = _b.subjects.isNotEmpty ? _b.subjects : (more?.subjects ?? const <String>[]);

            final rec = Library.i.savedOr(savedFrom(_b));
            final isDownloading = downloadingBooks.value.contains(_b.key);
            final owned = _owned;

            final pills = [
              if (_b.downloadUrl != null) 'Free EPUB',
              if (year.isNotEmpty) year,
              if (pages > 0) '$pages pages',
              if (pages > 0) 'About ${fmtDuration(pages * 280 * 60 ~/ 230)}',
            ];

            String primaryLabel = 'Read now';
            if (isDownloading) {
              primaryLabel = 'Downloading...';
            } else if (owned != null) {
              primaryLabel = owned.progress > 0
                  ? 'Resume · ${(owned.progress * 100).round()}%'
                  : 'Read now';
            } else if (_b.downloadUrl == null) {
              primaryLabel = _webUrl != null ? 'Open on web' : 'Catalogue entry';
            }

            return ListView(
              padding: const EdgeInsets.only(bottom: 40),
              children: [
                BookHeroArtwork(
                  title: _b.title,
                  author: _b.author,
                  coverUrl: _b.coverUrl,
                ),

                BookMetadataPills(pills: pills),

                BookActionBar(
                  primaryLabel: primaryLabel,
                  primaryIcon: isDownloading ? LucideIcons.loader2 : LucideIcons.bookOpen,
                  onPrimaryTap: () => _handlePrimaryAction(context),
                  onAskAiTap: () => _askAiAbout(context),
                  onNotesTap: () => showBookNotesSheet(
                    context,
                    title: _b.title,
                    initialNotes: rec.mark.notes.map((n) => n.text).join('\n'),
                    onSave: (notes) {
                      rec.mark.notes
                        ..clear()
                        ..addAll(notes.isNotEmpty ? [AudioNote(text: notes)] : []);
                      Library.i.savedChanged(rec);
                    },
                  ),
                  onMoreTap: () => showBookMarks(context, _b, canSave: true),
                ),

                BookAbstractSection(description: desc),

                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Text(
                    'Details',
                    style: AppType.title2(color: t.textPrimary).copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: BookSurfaceCard(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        if (_b.author.isNotEmpty) _detailRow(context, 'Author', _b.author),
                        if (publisher.isNotEmpty) _detailRow(context, 'Publisher', publisher),
                        if (year.isNotEmpty) _detailRow(context, 'Year', year),
                        if (pages > 0) _detailRow(context, 'Pages', '$pages'),
                        if (isbn.isNotEmpty) _detailRow(context, 'ISBN', isbn),
                        if (_b.source.isNotEmpty) _detailRow(context, 'Source', _b.source),
                      ],
                    ),
                  ),
                ),

                if (subjects.isNotEmpty) ...[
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
                        for (final s in subjects.take(12))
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
      ),
    );
  }

  Widget _detailRow(BuildContext context, String key, String value) {
    final t = Tokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(key, style: TextStyle(color: t.textSecondary, fontSize: 14)),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.textPrimary, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _askAiAbout(BuildContext context) async {
    if (!await ensureAi(context)) return;
    if (!context.mounted) return;
    showAiStream(
      context,
      title: 'About this book',
      subtitle: _b.title,
      make: () => Ai.aboutBook(Book(id: _b.key, title: _b.title, format: BookFormat.epub, path: '', description: _b.description, author: _b.author)),
      book: null,
    );
  }
}
