import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/search_box.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/book.dart';
import '../services/api_cache.dart';
import '../services/catalog_search.dart';
import '../services/library.dart';
import '../services/metadata.dart';
import '../widgets/find_book_card.dart';
import 'book_info_screen.dart';

const _screenTitle = 'Find books';
const _searchHint = 'Search books and authors';
const _caption = 'Free classics and the Open Library catalogue';
const _freeClassicsTitle = 'Free classics';
const _popularTitle = 'Popular';
const _savedTitle = 'Saved to read';
const _seeAll = 'See all';
const _retryLabel = 'Retry';
const _offlineTitle = "Can't reach the catalogue";
const _offlineBody = 'Check your connection, then try again.';
const _noResultsTitle = 'No books found';
const _noResultsBody = 'Try different keywords, authors, or subjects.';
const _noBooksYet = 'No books yet';
const _clearTooltip = 'Clear search';
const _backTooltip = 'Back';
const _freeLabel = 'Free to read';

const _shelfHeight = 250.0;
const _shelfCoverWidth = 110.0;
const _coverRadius = 8.0;
const _resultCoverWidth = 44.0;
const _resultCoverHeight = 64.0;

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _q = TextEditingController();
  List<BookInfo>? _searchResults;
  bool _searching = false;
  // Bumped on every search or clear, so a late response cannot overwrite a newer state.
  int _searchSeq = 0;

  List<BookInfo> _freeClassics = const [];
  List<BookInfo> _popular = const [];
  List<BookInfo> _topicBooks = const [];
  bool _loadingShelves = true;

  late final String _topic = (Metadata.keywords.toList()..shuffle()).first;
  late final String _topicTitle = _topic[0].toUpperCase() + _topic.substring(1);

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      _q.text = widget.initialQuery!.trim();
      _executeSearch(_q.text);
    }
    _loadShelves();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _loadShelves() async {
    setState(() => _loadingShelves = true);
    final results = await Future.wait([
      CatalogSearchService.freeClassics(),
      CatalogSearchService.popular(),
      CatalogSearchService.topic(_topic),
    ]);

    if (!mounted) return;
    setState(() {
      _freeClassics = results[0];
      _popular = results[1];
      _topicBooks = results[2];
      _loadingShelves = false;
    });
  }

  bool get _shelvesUnreachable =>
      _freeClassics.isEmpty && _popular.isEmpty && _topicBooks.isEmpty;

  Future<void> _executeSearch(String query) async {
    final q = query.trim();
    final seq = ++_searchSeq;
    if (q.isEmpty) {
      setState(() {
        _searchResults = null;
        _searching = false;
      });
      return;
    }

    setState(() => _searching = true);
    final r = await CatalogSearchService.search(q);
    if (!mounted || seq != _searchSeq) return;
    setState(() {
      _searchResults = r;
      _searching = false;
    });
  }

  void _clearSearch() {
    _q.clear();
    _searchSeq++;
    setState(() {
      _searchResults = null;
      _searching = false;
    });
  }

  void _openCategory(String title, List<BookInfo> books) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FindBooksCategoryScreen(title: title, books: books),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final showingResults = _searchResults != null || _searching;

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: _backTooltip,
                    icon: Icon(LucideIcons.chevronLeft, size: 24, color: t.textPrimary),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text(
                      _screenTitle,
                      style: AppType.display(color: t.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SearchBox(
                    historyKey: 'find-books',
                    controller: _q,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _executeSearch,
                    onChanged: (v) => setState(() {
                      if (v.isEmpty) _searchResults = null;
                    }),
                    decoration: InputDecoration(
                      hintText: _searchHint,
                      hintStyle: AppType.body(color: t.textSecondary),
                      isDense: true,
                      filled: true,
                      fillColor: t.raised,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      prefixIcon: Icon(LucideIcons.search, size: 20, color: t.textSecondary),
                      suffixIcon: _q.text.isNotEmpty
                          ? IconButton(
                              tooltip: _clearTooltip,
                              icon: Icon(LucideIcons.x, size: 18, color: t.textSecondary),
                              onPressed: _clearSearch,
                            )
                          : null,
                      border: _fieldBorder,
                      enabledBorder: _fieldBorder,
                      focusedBorder: _fieldBorder,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(_caption, style: AppType.subhead(color: t.textSecondary)),
                ],
              ),
            ),
            Expanded(
              child: showingResults ? _buildSearchResults(t) : _buildShelves(t),
            ),
          ],
        ),
      ),
    );
  }

  static final _fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(Tokens.radiusControl),
    borderSide: BorderSide.none,
  );

  Widget _buildSearchResults(Tokens t) {
    if (_searching) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        itemCount: 6,
        separatorBuilder: (_, _) => _rowDivider(t),
        itemBuilder: (_, _) => const _ResultSkeletonRow(),
      );
    }

    final results = _searchResults ?? const [];
    if (results.isEmpty) {
      return const EmptyState(
        icon: LucideIcons.bookX,
        title: _noResultsTitle,
        subtitle: _noResultsBody,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      itemCount: results.length,
      separatorBuilder: (_, _) => _rowDivider(t),
      itemBuilder: (context, i) => _ResultRow(
        book: results[i],
        onTap: () => openBookInfo(context, results[i]),
      ),
    );
  }

  Widget _buildShelves(Tokens t) {
    return ListenableBuilder(
      listenable: Library.i,
      builder: (context, _) {
        final saved = Library.i.wantToRead;

        return RefreshIndicator(
          onRefresh: () => ApiCache.fresh(_loadShelves),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              if (_loadingShelves) ...[
                const _ShelfSkeleton(title: _freeClassicsTitle),
                const _ShelfSkeleton(title: _popularTitle),
              ] else if (_shelvesUnreachable)
                EmptyState(
                  icon: LucideIcons.wifiOff,
                  title: _offlineTitle,
                  subtitle: _offlineBody,
                  action: PrimaryButton(_retryLabel, onTap: _loadShelves),
                )
              else ...[
                _ShelfRow(
                  title: _freeClassicsTitle,
                  books: _freeClassics,
                  onSeeAll: () => _openCategory(_freeClassicsTitle, _freeClassics),
                ),
                _ShelfRow(
                  title: _popularTitle,
                  books: _popular,
                  onSeeAll: () => _openCategory(_popularTitle, _popular),
                ),
                _ShelfRow(
                  title: _topicTitle,
                  books: _topicBooks,
                  onSeeAll: () => _openCategory(_topicTitle, _topicBooks),
                ),
              ],
              if (saved.isNotEmpty) _SavedShelfRow(saved: saved),
            ],
          ),
        );
      },
    );
  }

  Widget _rowDivider(Tokens t) => Divider(
        height: 1,
        thickness: 1,
        color: t.line,
        indent: _resultCoverWidth + 16,
      );
}

class _ShelfRow extends StatelessWidget {
  const _ShelfRow({
    required this.title,
    required this.books,
    required this.onSeeAll,
  });

  final String title;
  final List<BookInfo> books;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(title, style: AppType.title2(color: t.textPrimary)),
              ),
              InkWell(
                onTap: onSeeAll,
                borderRadius: BorderRadius.circular(Tokens.radiusPill),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Text(
                    _seeAll,
                    style: AppType.subhead(color: t.accentText).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: _shelfHeight,
          child: books.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(_noBooksYet, style: AppType.subhead(color: t.textSecondary)),
                  ),
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: books.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, i) => FindBookCard(
                    book: books[i],
                    width: _shelfCoverWidth,
                    onTap: () => openBookInfo(context, books[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _ShelfSkeleton extends StatelessWidget {
  const _ShelfSkeleton({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 8),
          child: Text(title, style: AppType.title2(color: t.textPrimary)),
        ),
        SizedBox(
          height: _shelfHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: 4,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, _) => const SizedBox(
              width: _shelfCoverWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: _shelfCoverWidth, height: _shelfCoverWidth * 1.5, radius: _coverRadius),
                  SizedBox(height: 8),
                  Skeleton(width: 90, height: 12),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SavedShelfRow extends StatelessWidget {
  const _SavedShelfRow({required this.saved});

  final List<SavedBook> saved;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 8),
          child: Row(
            children: [
              Icon(LucideIcons.bookmark, size: 20, color: t.accentText),
              const SizedBox(width: 8),
              Text(_savedTitle, style: AppType.title2(color: t.textPrimary)),
            ],
          ),
        ),
        SizedBox(
          height: _shelfHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: saved.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, i) {
              final info = infoFrom(saved[i]);
              return FindBookCard(
                book: info,
                width: _shelfCoverWidth,
                saved: true,
                onTap: () => openBookInfo(context, info),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.book, required this.onTap});

  final BookInfo book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final isFree = book.downloadUrl != null || book.source == 'gutenberg';

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(_coverRadius),
                child: SizedBox(
                  width: _resultCoverWidth,
                  height: _resultCoverHeight,
                  child: NetCover(url: book.coverUrl, title: book.title),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.callout(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      book.author.isNotEmpty ? book.author : 'Unknown Author',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.subhead(color: t.textSecondary),
                    ),
                    if (isFree)
                      Text(
                        _freeLabel,
                        style: AppType.footnote(color: t.accentText).copyWith(fontWeight: FontWeight.w600),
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
    );
  }
}

class _ResultSkeletonRow extends StatelessWidget {
  const _ResultSkeletonRow();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Skeleton(width: _resultCoverWidth, height: _resultCoverHeight, radius: _coverRadius),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Skeleton(width: 180, height: 14),
                SizedBox(height: 8),
                Skeleton(width: 120, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Full results list for one shelf ("See all").
class FindBooksCategoryScreen extends StatelessWidget {
  const FindBooksCategoryScreen({
    super.key,
    required this.title,
    required this.books,
  });

  final String title;
  final List<BookInfo> books;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        title: AppTitle(title),
      ),
      body: books.isEmpty
          ? const EmptyState(
              icon: LucideIcons.bookX,
              title: _noResultsTitle,
              subtitle: _noResultsBody,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              itemCount: books.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                thickness: 1,
                color: t.line,
                indent: _resultCoverWidth + 16,
              ),
              itemBuilder: (context, i) => _ResultRow(
                book: books[i],
                onTap: () => openBookInfo(context, books[i]),
              ),
            ),
    );
  }
}
