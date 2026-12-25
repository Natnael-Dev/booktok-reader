import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/settings.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/audiobook.dart';
import '../models/book.dart';
import '../models/podcast.dart';
import '../services/audio.dart';
import '../services/folders.dart';
import '../services/library.dart';
import '../services/podcasts.dart';
import '../widgets/library_filter_sheet.dart';
import 'audiobook_screen.dart';
import 'book_detail.dart';
import 'discover_screen.dart';
import 'folders_screen.dart';
import 'player_screen.dart';
import 'podcasts_view.dart';
import 'reader/reader_screen.dart';
import 'shell.dart';
import 'stats_screen.dart';

abstract final class _Copy {
  static const title = 'Library';
  static const statsTooltip = 'Statistics';
  static const collectionsTooltip = 'Collections';
  static const addTooltip = 'Add books';
  static const importFiles = 'Import files';
  static const findBooks = 'Find books';
  static const filterTooltip = 'Filter';
  static const gridTooltip = 'Show as grid';
  static const listTooltip = 'Show as list';
  static const moreTooltip = 'More actions';
  static const sortTitle = 'Sort by';
  static const segmentIds = ['all', 'books', 'audio', 'shows'];
  static const segmentLabels = ['All', 'Books', 'Audiobooks', 'Podcasts'];
  static const sortOptions = <(String, String)>[
    ('recent', 'Recent'),
    ('added', 'Added'),
    ('title', 'Title'),
    ('author', 'Author'),
    ('progress', 'Progress'),
  ];
  static const emptyTitle = 'Your shelf is clear';
  static const emptyBody =
      'Add PDF, EPUB or DOCX files, open them from any app with "Open with → BookTok", or grab free classics in Discover.';
  static const noMatchTitle = 'No books match your filter';
  static const noMatchBody = 'Try clearing search terms or changing status, format or collection filters.';
  static const resetFilters = 'Reset filters';
  static const unknownAuthor = 'Unknown author';
  static const finished = 'Finished';
  static const notStarted = 'Not started';
  static const seeAll = 'See all';
  static const audiobooks = 'Audiobooks';
  static const podcasts = 'Podcasts';
  static const addToCollection = 'Add to collection';
  static const addToFavourites = 'Add to favourites';
  static const removeFromFavourites = 'Remove from favourites';
  static const bookInfo = 'Book info';
  static const delete = 'Delete';
  static const removeBookTitle = 'Remove book';
  static const collectionsHeading = 'Collections';
  static const noCollections = 'No collections yet.';
  static const newCollection = '+ New collection';
  static const newCollectionTitle = 'New collection';

  static String bookCount(int n) => '$n ${n == 1 ? 'book' : 'books'}';
  static String processing(int n) => 'Processing $n file${n > 1 ? 's' : ''}';
  static String removeBookBody(String bookTitle) =>
      'Deletes "$bookTitle", its highlights and bookmarks from BookTok. Reading stats are kept.';
  static String sectionTitle(String name, int n) => '$name · $n';
}

/// Default book view is a 2-column grid.
const int _gridColumns = 2;

Future<void> importBooks(BuildContext context) async {
  final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'epub', 'docx']);
  var n = 0;
  for (final f in files) {
    if (f.path == null) continue;
    try {
      await Library.i.importFile(f.path!, displayName: f.name);
      n++;
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }
  if (context.mounted && n > 0) toast(context, '$n added');
}

void openBook(BuildContext context, Book b) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReaderScreen(book: b)));

void openDetail(BuildContext context, Book b) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookDetail(book: b)));

void _openFindBooks(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiscoverScreen()));

String _bookMeta(Book b) => '${b.author.isNotEmpty ? b.author : _Copy.unknownAuthor} · ${b.formatLabel}';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  /// Type segment: 'all', 'books', 'audio' or 'shows'.
  String _segment = 'all';
  LibraryFilterState _filter = LibraryFilterState();

  /// The collection filter only applies while that collection still exists (it may have been deleted).
  bool get _folderFiltered => _filter.folderId != 'all' && Library.i.folders.any((f) => f.id == _filter.folderId);

  List<Book> _visibleBooks() {
    final lib = Library.i;
    var list = lib.books.where((b) {
      // 1. Type segment
      if (_segment == 'audio' || _segment == 'shows') return false;

      // 2. Filter sheet: collection
      if (_folderFiltered && !b.folderIds.contains(_filter.folderId)) return false;

      // 3. Filter sheet: status
      switch (_filter.status) {
        case 'reading':
          if (b.status != ReadStatus.reading) return false;
        case 'unread':
          if (b.status != ReadStatus.unread) return false;
        case 'finished':
          if (b.status != ReadStatus.finished) return false;
        case 'all':
        default:
          break;
      }

      // 4. Filter sheet: format
      if (_filter.format != 'all') {
        if (_filter.format == 'audio') return false;
        if (b.format.name.toLowerCase() != _filter.format.toLowerCase()) return false;
      }

      // 5. Filter sheet: favourites
      if (_filter.favouritesOnly && !b.favorite) return false;

      // 6. Filter sheet: search
      if (_filter.searchQuery.isNotEmpty) {
        final q = _filter.searchQuery.toLowerCase();
        final matchTitle = b.title.toLowerCase().contains(q);
        final matchAuthor = b.author.toLowerCase().contains(q);
        if (!matchTitle && !matchAuthor) return false;
      }

      return true;
    }).toList();

    int cmpDate(DateTime? a, DateTime? b) => (b ?? DateTime(1970)).compareTo(a ?? DateTime(1970));
    switch (Settings.i.librarySort) {
      case 'title':
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case 'author':
        list.sort((a, b) => a.author.toLowerCase().compareTo(b.author.toLowerCase()));
      case 'added':
        list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
      case 'progress':
        list.sort((a, b) => b.progress.compareTo(a.progress));
      default:
        list.sort((a, b) => cmpDate(a.lastOpenedAt ?? a.addedAt, b.lastOpenedAt ?? b.addedAt));
    }
    return lib.newFirst(list);
  }

  List<Audiobook> _matchingAudio() {
    if (_segment != 'all' && _segment != 'audio') return const [];
    return AudioLibrary.i.recent.where((b) {
      if (_folderFiltered && !b.folderIds.contains(_filter.folderId)) return false;
      if (_filter.format != 'all' && _filter.format != 'audio') return false;
      if (_filter.favouritesOnly && !b.mark.favorite) return false;
      switch (_filter.status) {
        case 'reading':
          if (b.finished || b.progress <= 0) return false;
        case 'unread':
          if (b.finished || b.progress > 0) return false;
        case 'finished':
          if (!b.finished) return false;
        case 'all':
        default:
          break;
      }
      if (_filter.searchQuery.isNotEmpty) {
        final q = _filter.searchQuery.toLowerCase();
        final matchTitle = b.title.toLowerCase().contains(q);
        final matchAuthor = b.author.toLowerCase().contains(q);
        if (!matchTitle && !matchAuthor) return false;
      }
      return true;
    }).toList();
  }

  List<Podcast> _matchingShows() {
    if (_segment != 'all' && _segment != 'shows') return const [];
    final pods = Podcasts.i;
    return pods.subscriptions.where((x) {
      if (_folderFiltered && !pods.foldersOf(x.feedUrl).contains(_filter.folderId)) return false;
      if (_filter.format != 'all' && _filter.format != 'audio') return false;
      if (_filter.favouritesOnly && !pods.showMark(x.feedUrl).favorite) return false;
      final stages = x.episodes.map(pods.stage).toList();
      switch (_filter.status) {
        case 'reading':
          if (!stages.contains('started')) return false;
        case 'unread':
          if (!stages.every((e) => e == 'unplayed')) return false;
        case 'finished':
          if (stages.isEmpty || !stages.every((e) => e == 'played')) return false;
        case 'all':
        default:
          break;
      }
      if (_filter.searchQuery.isNotEmpty) {
        final q = _filter.searchQuery.toLowerCase();
        final matchTitle = x.title.toLowerCase().contains(q);
        final matchAuthor = x.author.toLowerCase().contains(q);
        if (!matchTitle && !matchAuthor) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([Library.i, Settings.i, AudioLibrary.i, Podcasts.i]),
      builder: (context, _) {
        final lib = Library.i;
        // A collection deleted elsewhere must not leave the filter active or show an empty state.
        _filter.dropFolderIfMissing(lib.folders.map((f) => f.id));
        final books = _visibleBooks();
        final audio = _matchingAudio();
        final shows = _matchingShows();
        final s = Settings.i;

        final isTotalEmpty = lib.books.isEmpty && AudioLibrary.i.books.isEmpty && Podcasts.i.subscriptions.isEmpty;
        final showBooks = _segment == 'all' || _segment == 'books';
        final showFilteredEmpty = showBooks && (_segment == 'books' || _filter.isActive);

        return LargeTitleScaffold(
          title: _Copy.title,
          actions: [
            IconCircleButton(
              icon: LucideIcons.chartColumn,
              tooltip: _Copy.statsTooltip,
              onPressed: () => openStats(context),
            ),
            IconCircleButton(
              icon: LucideIcons.folder,
              tooltip: _Copy.collectionsTooltip,
              onPressed: () => openFolders(context, FolderKind.books),
            ),
            _addMenu(context, t),
          ],
          slivers: [
            // 1. Type segment (All · Books · Audiobooks · Podcasts)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: SegmentedX<String>(
                  values: _Copy.segmentIds,
                  labels: _Copy.segmentLabels,
                  value: _segment,
                  onChanged: (v) => setState(() => _segment = v),
                ),
              ),
            ),

            // 2. Importing progress
            ValueListenableBuilder<Map<String, double>>(
              valueListenable: lib.importing,
              builder: (context, m, _) => SliverToBoxAdapter(
                child: m.isEmpty ? const SizedBox.shrink() : _importBanner(t, m),
              ),
            ),

            // 3. Toolbar: count, sort, filter, view toggle
            if (showBooks && !isTotalEmpty)
              SliverToBoxAdapter(child: _toolbar(context, t, books.length)),

            // 4. Books: empty states, grid or list
            if (isTotalEmpty)
              SliverToBoxAdapter(child: _emptyLibrary(context))
            else if (showBooks && books.isEmpty)
              SliverToBoxAdapter(child: showFilteredEmpty ? _filteredEmpty() : const SizedBox.shrink())
            else if (showBooks && s.libraryGrid)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                sliver: SliverLayoutBuilder(
                  builder: (context, c) {
                    const gutter = 16.0;
                    final tileW = (c.crossAxisExtent - gutter * (_gridColumns - 1)) / _gridColumns;
                    // Covers are 2:3, so the cover height is 1.5 x width. The text block follows the font scale.
                    final extent = tileW * 1.5 + _gridTextHeight(MediaQuery.textScalerOf(context));
                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: _gridColumns,
                        mainAxisSpacing: 20,
                        crossAxisSpacing: gutter,
                        mainAxisExtent: extent,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (c, i) => _BookGridTile(book: books[i]),
                        childCount: books.length,
                      ),
                    );
                  },
                ),
              )
            else if (showBooks)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                sliver: SliverList.builder(
                  itemCount: books.length,
                  itemBuilder: (c, i) => _BookListRow(book: books[i], showDivider: i < books.length - 1),
                ),
              ),

            // 5. Audiobooks
            if (audio.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _StripHeader(_Copy.audiobooks, audio.length, tab: 2, showSeeAll: _segment == 'all'),
              ),
              SliverToBoxAdapter(
                child: _Tiles(
                  strip: _segment == 'all',
                  builder: (w) => [
                    for (final b in _segment == 'all' ? audio.take(14) : audio) _AudioTile(book: b, width: w),
                  ],
                ),
              ),
            ],

            // 6. Podcasts
            if (shows.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _StripHeader(_Copy.podcasts, shows.length, tab: 3, showSeeAll: _segment == 'all'),
              ),
              SliverToBoxAdapter(
                child: _Tiles(
                  strip: _segment == 'all',
                  builder: (w) => [
                    for (final x in _segment == 'all' ? shows.take(14) : shows) ShowTile(show: x, width: w),
                  ],
                ),
              ),
            ],

            // The shell adds clearance for the tab bar and mini player.
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        );
      },
    );
  }

  /// The "+" in accent text: import files or find books.
  Widget _addMenu(BuildContext context, Tokens t) {
    return PopupMenuButton<String>(
      tooltip: _Copy.addTooltip,
      padding: EdgeInsets.zero,
      onSelected: (v) {
        if (v == 'import') {
          importBooks(context);
        } else if (v == 'find') {
          _openFindBooks(context);
        }
      },
      color: t.raised,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tokens.radiusControl)),
      itemBuilder: (_) => [
        PopupMenuItem(value: 'import', child: _menuItem(t, LucideIcons.filePlus, _Copy.importFiles)),
        PopupMenuItem(value: 'find', child: _menuItem(t, LucideIcons.compass, _Copy.findBooks)),
      ],
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(LucideIcons.plus, size: 24, color: t.accentText),
      ),
    );
  }

  Widget _menuItem(Tokens t, IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 18, color: t.textPrimary),
        const SizedBox(width: 10),
        Text(label, style: AppType.body(color: t.textPrimary)),
      ],
    );
  }

  Widget _importBanner(Tokens t, Map<String, double> m) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: BorderRadius.circular(Tokens.radiusCard),
        ),
        child: Row(
          children: [
            const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.5)),
            const SizedBox(width: 12),
            Expanded(child: Text(_Copy.processing(m.length), style: AppType.subhead(color: t.textPrimary))),
            Text('${(m.values.first * 100).round()}%', style: AppType.subhead(color: t.textPrimary)),
          ],
        ),
      ),
    );
  }

  Widget _toolbar(BuildContext context, Tokens t, int count) {
    final isGrid = Settings.i.libraryGrid;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _Copy.bookCount(count),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.headline(color: t.textPrimary),
            ),
          ),
          _SortControl(current: Settings.i.librarySort),
          _filterButton(context, t),
          IconCircleButton(
            icon: isGrid ? LucideIcons.list : LucideIcons.layoutGrid,
            tooltip: isGrid ? _Copy.listTooltip : _Copy.gridTooltip,
            color: t.textPrimary,
            onPressed: () => Settings.i.libraryGrid = !isGrid,
          ),
        ],
      ),
    );
  }

  Widget _filterButton(BuildContext context, Tokens t) {
    final active = _filter.isActive;
    return Stack(
      alignment: Alignment.center,
      children: [
        IconCircleButton(
          icon: LucideIcons.slidersHorizontal,
          tooltip: _Copy.filterTooltip,
          color: active ? t.accentText : t.textPrimary,
          onPressed: () => LibraryFilterSheet.show(
            context,
            currentFilter: _filter,
            onApply: (newState) => setState(() => _filter = newState),
          ),
        ),
        if (active)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: t.accent, shape: BoxShape.circle),
            ),
          ),
      ],
    );
  }

  Widget _emptyLibrary(BuildContext context) {
    return EmptyState(
      title: _Copy.emptyTitle,
      subtitle: _Copy.emptyBody,
      icon: LucideIcons.bookOpen,
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(_Copy.importFiles, icon: LucideIcons.filePlus, onTap: () => importBooks(context)),
          const SizedBox(height: 12),
          SecondaryButton(label: _Copy.findBooks, onPressed: () => _openFindBooks(context)),
        ],
      ),
    );
  }

  Widget _filteredEmpty() {
    return EmptyState(
      title: _Copy.noMatchTitle,
      subtitle: _Copy.noMatchBody,
      icon: LucideIcons.searchX,
      action: SecondaryButton(
        label: _Copy.resetFilters,
        onPressed: () => setState(() {
          _filter.clear();
          _segment = 'all';
        }),
      ),
    );
  }

  /// Height of a grid tile's text block: a 2-line title and one meta line, at the user's font scale.
  static double _gridTextHeight(TextScaler sc) {
    final titleSize = AppType.callout().fontSize!;
    final metaSize = AppType.subhead().fontSize!;
    return 8 + sc.scale(titleSize * 1.2) * 2 + 2 + sc.scale(metaSize * 1.2) + 4;
  }
}

/// Sort label that opens the sort sheet.
class _SortControl extends StatelessWidget {
  const _SortControl({required this.current});
  final String current;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final label = _Copy.sortOptions.firstWhere((o) => o.$1 == current, orElse: () => _Copy.sortOptions.first).$2;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showSortSheet(context),
      child: Semantics(
        button: true,
        label: 'Sort: $label',
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Center(
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: AppType.subhead(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(width: 4),
                Icon(LucideIcons.chevronDown, size: 14, color: t.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showSortSheet(BuildContext context) {
  return showSheet(
    context,
    builder: (ctx) {
      final t = Tokens.of(ctx);
      final current = Settings.i.librarySort;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_Copy.sortTitle, style: AppType.title2(color: t.textPrimary)),
              const SizedBox(height: 8),
              for (final (i, opt) in _Copy.sortOptions.indexed)
                ListRowX(
                  title: opt.$2,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  showDivider: i < _Copy.sortOptions.length - 1,
                  trailing: opt.$1 == current ? Icon(LucideIcons.check, size: 18, color: t.accentText) : null,
                  onTap: () {
                    Settings.i.librarySort = opt.$1;
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _BookGridTile extends StatelessWidget {
  const _BookGridTile({required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return GestureDetector(
      onTap: () => openBook(context, book),
      onLongPress: () {
        haptic(true);
        showBookActions(context, book);
      },
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Hero(
              tag: 'hero_book_cover_${book.id}',
              child: Cover(book, showProgress: Settings.i.showProgressOnCovers),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            book.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppType.callout(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600, height: 1.2),
          ),
          const SizedBox(height: 2),
          Text(
            _bookMeta(book),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.subhead(color: t.textSecondary).copyWith(height: 1.2),
          ),
        ],
      ),
    );
  }
}

class _BookListRow extends StatelessWidget {
  const _BookListRow({required this.book, required this.showDivider});
  final Book book;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final finished = book.status == ReadStatus.finished;
    final pct = (book.progress * 100).round();
    final progressLabel = finished ? _Copy.finished : (pct > 0 ? '$pct%' : _Copy.notStarted);

    return GestureDetector(
      onLongPress: () {
        haptic(true);
        showBookActions(context, book);
      },
      child: ListRowX(
        title: book.title,
        subtitle: _bookMeta(book),
        padding: EdgeInsets.zero,
        showDivider: showDivider,
        leading: SizedBox(
          width: 44,
          height: 64,
          child: Hero(
            tag: 'hero_book_cover_${book.id}',
            child: Cover(book, showProgress: Settings.i.showProgressOnCovers),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              progressLabel,
              style: AppType.subhead(color: finished ? t.success : t.textSecondary),
            ),
            IconCircleButton(
              icon: LucideIcons.moreVertical,
              tooltip: _Copy.moreTooltip,
              iconSize: 18,
              color: t.textSecondary,
              onPressed: () => showBookActions(context, book),
            ),
          ],
        ),
        onTap: () => openBook(context, book),
      ),
    );
  }
}

Future<void> showBookActions(BuildContext context, Book book) async {
  await showSheet(
    context,
    builder: (ctx) {
      return ListenableBuilder(
        listenable: Library.i,
        builder: (ctx, _) {
          final t = Tokens.of(ctx);

          Widget item(IconData icon, String title, VoidCallback onTap, {Color? color}) {
            return InkWell(
              onTap: () {
                haptic();
                onTap();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: color ?? t.textPrimary),
                    const SizedBox(width: 14),
                    Text(
                      title,
                      style: AppType.callout(color: color ?? t.textPrimary).copyWith(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            );
          }

          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 44,
                          height: 66,
                          child: Cover(book, showProgress: false),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                book.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppType.headline(color: t.textPrimary),
                              ),
                              if (book.author.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  book.author,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppType.subhead(color: t.textSecondary),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(color: t.line, height: 1),
                  const SizedBox(height: 6),
                  item(LucideIcons.folderPlus, _Copy.addToCollection, () async {
                    Navigator.pop(ctx);
                    await _showAddToCollectionDialog(context, book);
                  }),
                  item(
                    book.favorite ? LucideIcons.starOff : LucideIcons.star,
                    book.favorite ? _Copy.removeFromFavourites : _Copy.addToFavourites,
                    () {
                      book.favorite = !book.favorite;
                      Library.i.touch(book);
                      Navigator.pop(ctx);
                    },
                    color: book.favorite ? t.warning : null,
                  ),
                  item(LucideIcons.info, _Copy.bookInfo, () {
                    Navigator.pop(ctx);
                    openDetail(context, book);
                  }),
                  item(LucideIcons.trash2, _Copy.delete, () async {
                    Navigator.pop(ctx);
                    final confirmed = await confirm(
                      context,
                      _Copy.removeBookTitle,
                      _Copy.removeBookBody(book.title),
                    );
                    if (confirmed) {
                      await Library.i.remove(book);
                    }
                  }, color: t.error),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> _showAddToCollectionDialog(BuildContext context, Book book) async {
  await showSheet(
    context,
    builder: (ctx) {
      return ListenableBuilder(
        listenable: Library.i,
        builder: (ctx, _) {
          final t = Tokens.of(ctx);
          final folders = Library.i.folders;

          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_Copy.collectionsHeading, style: AppType.title2(color: t.textPrimary)),
                  const SizedBox(height: 14),
                  if (folders.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(_Copy.noCollections, style: AppType.body(color: t.textSecondary)),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final f in folders)
                          AppChip(
                            label: f.name,
                            selected: book.folderIds.contains(f.id),
                            onSelected: (_) => Library.i.toggleFolder(book, f),
                          ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  SecondaryButton(
                    label: _Copy.newCollection,
                    onPressed: () async {
                      final n = await promptText(ctx, title: _Copy.newCollectionTitle);
                      if (n != null && n.trim().isNotEmpty) {
                        final newFolder = Library.i.addFolder(n.trim());
                        Library.i.toggleFolder(book, newFolder);
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _StripHeader extends StatelessWidget {
  const _StripHeader(this.title, this.count, {required this.tab, required this.showSeeAll});
  final String title;
  final int count;
  final int tab;
  final bool showSeeAll;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return SectionHeader(
      '',
      _Copy.sectionTitle(title, count),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      trailing: showSeeAll
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => shellTab.value = tab,
              child: SizedBox(
                height: 44,
                child: Center(
                  child: Text(
                    _Copy.seeAll,
                    style: AppType.subhead(color: t.accentText).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.strip, required this.builder});
  final bool strip;
  final List<Widget> Function(double width) builder;

  @override
  Widget build(BuildContext context) {
    if (strip) {
      final children = builder(96);
      return SizedBox(
        height: 102 + MediaQuery.textScalerOf(context).scale(32) + 6,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: children.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => children[i],
        ),
      );
    }
    final w = (MediaQuery.of(context).size.width - 40 - 24) / 3;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Wrap(spacing: 12, runSpacing: 16, children: builder(w)),
    );
  }
}

class _AudioTile extends StatelessWidget {
  const _AudioTile({required this.book, required this.width});
  final Audiobook book;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return GestureDetector(
      onTap: () => openAudiobook(context, book),
      onLongPress: () {
        haptic(true);
        showAudiobookActions(context, book);
      },
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AudioCover(book, showProgress: Settings.i.showProgressOnCovers),
            const SizedBox(height: 6),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppType.footnote(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600, height: 1.15),
            ),
          ],
        ),
      ),
    );
  }
}
