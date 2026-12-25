import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/search_box.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/audiobook.dart';
import '../services/api_cache.dart';
import '../services/audio.dart';
import '../services/folders.dart';
import '../services/downloads.dart';
import '../services/free_audio.dart';
import 'audiobook_create.dart';
import 'audiobook_screen.dart';
import 'audiobook_detail_widgets.dart';
import 'audio_widgets.dart';
import 'folders_screen.dart';
import 'book_info_screen.dart' show NetCover;
import 'player_screen.dart';
import 'media_card.dart';
import 'recently_added.dart';

abstract final class _Copy {
  static const title = 'Audio';
  static const collections = 'Collections';
  static const addFiles = 'Add audio files';
  static const tabMyAudio = 'my_audio';
  static const tabDiscover = 'discover';
  static const myAudio = 'My Audio';
  static const discover = 'Discover';
  static const filterAll = 'all';
  static const filterFav = 'fav';
  static const shelf = 'Shelf';
  static const favourites = 'Favourites';
  static const sortPrefix = 'Sort: ';
  static const sortSheetTitle = 'Sort and filter';
  static const favouritesOnly = 'Favourites only';
  static const noFavourites = 'No favourites yet';
  static const continueListening = 'Continue listening';
  static const chapterPrefix = 'Ch. ';
  static const play = 'Play';
  static const pause = 'Pause';
  static const searchHint = 'Title or author';
  static const searchTooltip = 'Search';
  static const discoverCaption = 'Free public-domain audiobooks read by volunteers';
  static const browse = 'Browse';
  static const results = 'Results';
  static const nothingFound = 'Nothing found';
  static const nothingFoundBody = 'Check the spelling, or try the author.';
  static const offlineTitle = 'Couldn’t reach the catalogue';
  static const offlineBody = 'Check your connection, then try again.';
  static const retry = 'Retry';
  static const skeletonRows = 6;
  static const heroCover = 64.0;
  static const sortLabels = {
    'recent': 'Recent',
    'title': 'Title',
    'author': 'Author',
    'rating': 'Rating',
    'progress': 'Progress',
  };
}

class AudiobooksScreen extends StatefulWidget {
  const AudiobooksScreen({super.key});

  @override
  State<AudiobooksScreen> createState() => _AudiobooksScreenState();
}

class _AudiobooksScreenState extends State<AudiobooksScreen> {
  String _tab = _Copy.tabMyAudio;

  /// 'all' or 'fav'.
  String _shelfFilter = _Copy.filterAll;
  String _shelfSort = 'recent';
  final _q = TextEditingController();
  List<FreeAudiobook>? _results;
  bool _loading = false;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    FreeAudio.unreachable = false;
    setState(() => _loading = true);
    final q = _q.text.trim();
    final results = await Future.wait([
      FreeAudio.librivox(q).catchError((_) => <FreeAudiobook>[]),
      FreeAudio.archive(q).catchError((_) => <FreeAudiobook>[]),
    ]);
    final merged = deduplicateFreeAudiobooks(results[0], results[1]);
    if (!mounted) return;
    setState(() {
      _results = merged;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([AudioLibrary.i, Player.i]),
      builder: (context, _) => RefreshIndicator(
        onRefresh: () async {
          if (_tab == _Copy.tabDiscover) await ApiCache.fresh(_search);
        },
        child: LargeTitleScaffold(
          title: _Copy.title,
          actions: [
            IconCircleButton(
              icon: LucideIcons.folder,
              tooltip: _Copy.collections,
              onPressed: () => openFolders(context, FolderKind.audio),
            ),
            IconCircleButton(
              icon: LucideIcons.plus,
              color: t.accentText,
              tooltip: _Copy.addFiles,
              onPressed: () => addAudiobookFromFiles(context),
            ),
          ],
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: SegmentedX<String>(
                  values: const [_Copy.tabMyAudio, _Copy.tabDiscover],
                  labels: const [_Copy.myAudio, _Copy.discover],
                  value: _tab,
                  onChanged: (v) {
                    setState(() => _tab = v);
                    if (v == _Copy.tabDiscover && _results == null) _search();
                  },
                ),
              ),
            ),
            if (_tab == _Copy.tabMyAudio) ..._shelf(context) else ..._discover(context),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  List<Widget> _shelf(BuildContext context) {
    final t = Tokens.of(context);
    final all = AudioLibrary.i.recent;
    final books = all.where((b) => _shelfFilter == _Copy.filterAll || b.mark.favorite).toList();
    switch (_shelfSort) {
      case 'title':
        books.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case 'author':
        books.sort((a, b) => a.author.toLowerCase().compareTo(b.author.toLowerCase()));
      case 'rating':
        books.sort((a, b) => b.mark.rating.compareTo(a.mark.rating));
      case 'progress':
        books.sort((a, b) => b.progress.compareTo(a.progress));
    }

    if (all.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyAudioState(
            onAddFiles: () => addAudiobookFromFiles(context),
            onBrowseFree: () {
              setState(() => _tab = _Copy.tabDiscover);
              if (_results == null) _search();
            },
          ),
        ),
      ];
    }

    final current = _shelfFilter == _Copy.filterAll ? books.where((b) => !b.finished && (b.lastPlayedAt != null)).firstOrNull : null;

    return [
      if (current != null) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(_Copy.continueListening, style: AppType.title2(color: t.textPrimary)),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: _ContinueListening(book: current),
          ),
        ),
      ],
      if (_shelfFilter == _Copy.filterAll) const SliverToBoxAdapter(child: RecentlyAdded(kinds: {AddedKind.audio})),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${_shelfFilter == _Copy.filterFav ? _Copy.favourites : _Copy.shelf} · ${books.length}',
                  style: AppType.title2(color: t.textPrimary),
                ),
              ),
              TextButton(
                onPressed: () => _openSortSheet(context),
                child: Text(
                  '${_Copy.sortPrefix}${_Copy.sortLabels[_shelfSort] ?? ''}',
                  style: AppType.subhead(color: t.accentText),
                ),
              ),
            ],
          ),
        ),
      ),
      if (books.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Text(_Copy.noFavourites, style: AppType.body(color: t.textSecondary)),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.builder(
            itemCount: books.length,
            itemBuilder: (context, i) {
              final b = books[i];
              return MyAudioRow(
                book: b,
                showDivider: i < books.length - 1,
                onTap: () => openAudiobook(context, b),
                onLongPress: () {
                  haptic(true);
                  showAudiobookActions(context, b);
                },
              );
            },
          ),
        ),
    ];
  }

  /// Sort and favourites filter, in a sheet rather than chips.
  Future<void> _openSortSheet(BuildContext context) {
    return showSheet<void>(
      context,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) {
          void update(VoidCallback change) {
            setState(change);
            setSheet(() {});
          }

          final t = Tokens.of(context);
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 16 + MediaQuery.viewPaddingOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_Copy.sortSheetTitle, style: AppType.title2(color: t.textPrimary)),
                const SizedBox(height: 8),
                for (final e in _Copy.sortLabels.entries)
                  _SheetRow(
                    label: e.value,
                    selected: _shelfSort == e.key,
                    onTap: () => update(() => _shelfSort = e.key),
                  ),
                const SizedBox(height: 8),
                _SheetRow(
                  label: _Copy.favouritesOnly,
                  selected: _shelfFilter == _Copy.filterFav,
                  onTap: () => update(() => _shelfFilter = _shelfFilter == _Copy.filterFav ? _Copy.filterAll : _Copy.filterFav),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _discover(BuildContext context) {
    final t = Tokens.of(context);
    final results = _results ?? const <FreeAudiobook>[];
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SearchBox(
                historyKey: 'free-audiobooks',
                controller: _q,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: _Copy.searchHint,
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                  suffixIcon: IconButton(
                    tooltip: _Copy.searchTooltip,
                    icon: const Icon(LucideIcons.arrowRight, size: 18),
                    onPressed: _search,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(_Copy.discoverCaption, style: AppType.footnote(color: t.textSecondary)),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Text(
            _q.text.isEmpty ? _Copy.browse : '${_Copy.results} · ${results.length}',
            style: AppType.title2(color: t.textPrimary),
          ),
        ),
      ),
      if (_loading)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.builder(
            itemCount: _Copy.skeletonRows,
            itemBuilder: (_, _) => const AudioRowSkeleton(),
          ),
        )
      else if (results.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: FreeAudio.unreachable
              ? EmptyState(
                  title: _Copy.offlineTitle,
                  subtitle: _Copy.offlineBody,
                  icon: LucideIcons.wifiOff,
                  action: SecondaryButton(label: _Copy.retry, icon: LucideIcons.refreshCw, onPressed: _search),
                )
              : EmptyState(
                  title: _Copy.nothingFound,
                  subtitle: _Copy.nothingFoundBody,
                  icon: LucideIcons.search,
                ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.builder(
            itemCount: results.length,
            itemBuilder: (context, i) {
              final f = results[i];
              return DiscoverRow(
                book: f,
                isShelved: AudioLibrary.i.shelved(f),
                showDivider: i < results.length - 1,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => FreeAudiobookScreen(book: f)),
                ),
              );
            },
          ),
        ),
    ];
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              Expanded(child: Text(label, style: AppType.body(color: t.textPrimary))),
              if (selected) Icon(LucideIcons.check, size: 20, color: t.accentText),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Continue listening" hero: one soft card with the most recent in-progress book.
class _ContinueListening extends StatelessWidget {
  const _ContinueListening({required this.book});
  final Audiobook book;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final active = Player.i.book?.id == book.id;
    final playing = active && Player.i.playing;
    final ch = book.tracks.isEmpty ? '' : book.tracks[book.trackIndex.clamp(0, book.tracks.length - 1)].title;
    final chapter = book.tracks.isEmpty ? '' : '${_Copy.chapterPrefix}${book.trackIndex + 1} · $ch';
    return ClipRRect(
      borderRadius: BorderRadius.circular(Tokens.radiusHero),
      child: Material(
        color: t.surface,
        child: InkWell(
          onTap: () => playAudiobook(context, book),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SizedBox(
                  width: _Copy.heroCover,
                  height: _Copy.heroCover,
                  child: AudioCover(book, shadow: false, radius: Tokens.radiusControl),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.headline(color: t.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        chapter,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.footnote(color: t.textSecondary),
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
                const SizedBox(width: 12),
                Semantics(
                  button: true,
                  label: playing ? _Copy.pause : _Copy.play,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Material(
                      color: t.accent,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          haptic(true);
                          if (active) {
                            Player.i.toggle();
                          } else {
                            Player.i.open(book);
                          }
                        },
                        child: Icon(playing ? LucideIcons.pause : LucideIcons.play, size: 20, color: t.onAccent),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FreeCover extends StatelessWidget {
  const _FreeCover(this.f);
  final FreeAudiobook f;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(t.zen ? 12 : t.radius + 2),
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: 100,
          height: 150,
          child: NetCover(url: f.coverUrl, title: f.title),
        ),
      ),
    );
  }
}

/// Details for a free catalogue audiobook, with its chapter list.
class FreeAudiobookScreen extends StatefulWidget {
  const FreeAudiobookScreen({super.key, required this.book, this.loadTracks});
  final FreeAudiobook book;
  final Future<List<AudioTrack>> Function()? loadTracks;

  @override
  State<FreeAudiobookScreen> createState() => _FreeAudiobookScreenState();
}

class _FreeAudiobookScreenState extends State<FreeAudiobookScreen> {
  late Future<List<AudioTrack>> _tracks = _load();

  Future<List<AudioTrack>> _load() {
    if (widget.loadTracks != null) return widget.loadTracks!();
    FreeAudio.unreachable = false;
    return FreeAudio.tracks(widget.book);
  }

  bool _adding = false;

  /// null: not looked yet · true: looking · false: looked, nothing found.
  bool? _findingText;

  Audiobook? get _shelved =>
      AudioLibrary.i.books.where((b) => b.source == widget.book.source && b.sourceKey == widget.book.key).firstOrNull;

  /// Puts the book on the shelf, attaching its free text when Gutenberg has it.
  Future<Audiobook?> _shelve() async {
    final have = _shelved;
    if (have != null) return have;
    final tracks = await _tracks;
    if (tracks.isEmpty) throw 'No playable audio in this item';
    final b = await AudioLibrary.i.addFree(widget.book, tracks);
    _findText(b);
    return b;
  }

  Future<void> _findText(Audiobook b) async {
    if (b.bookId != null || _findingText == true) return;
    setState(() => _findingText = true);
    final book = await AudioLibrary.i.attachFreeText(b);
    if (!mounted) return;
    setState(() => _findingText = book == null ? false : null);
    if (book != null) toast(context, 'Book text attached: read along');
  }

  Future<void> _play({int? track}) async {
    setState(() => _adding = true);
    try {
      final b = await _shelve();
      if (b != null && mounted) playAudiobook(context, b, track: track);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _download() async {
    try {
      final b = await _shelve();
      if (b == null) return;
      final ok = await AudioLibrary.i.download(b);
      if (mounted && !ok && !Downloads.i.cancelled(b.id)) toast(context, 'Download stopped. Tap again to resume.');
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final f = widget.book;
    return Scaffold(
      appBar: AppBar(
        title: AppTitle(f.sourceName),
        actions: [
          IconButton(
            tooltip: 'Share card',
            onPressed: () => showMediaCard(
              context,
              ShareItem(
                kind: 'Audiobook',
                title: f.title,
                subtitle: f.author,
                detail: f.seconds > 0 ? fmtDuration(f.seconds) : '',
                about: f.description,
                coverUrl: f.coverUrl,
              ),
            ),
            icon: const Icon(LucideIcons.share2),
          ),
        ],
      ),
      body: FutureBuilder<List<AudioTrack>>(
        future: _tracks,
        builder: (context, snap) {
          final tracks = snap.data ?? const <AudioTrack>[];
          final total = tracks.fold(0, (a, x) => a + x.ms) ~/ 1000;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              AudioDetailHero(cover: _FreeCover(f), title: f.title, author: f.author,
                facts: [
                  if ((total > 0 ? total : f.seconds) > 0) fmtDuration(total > 0 ? total : f.seconds),
                  if (tracks.isNotEmpty) '${tracks.length} chapters',
                  if (f.language.isNotEmpty) f.language,
                ].join(' · ')),
              const SizedBox(height: 18),
              PrimaryButton(
                _adding ? 'Loading…' : (AudioLibrary.i.shelved(f) ? 'Continue listening' : 'Add to My Audio and play'),
                icon: LucideIcons.play,
                expand: true,
                onTap: _adding || tracks.isEmpty ? null : () => _play(),
              ),
              const SizedBox(height: 10),
              ListenableBuilder(
                listenable: Listenable.merge([AudioLibrary.i, Downloads.i]),
                builder: (context, _) {
                  final b = _shelved;
                  final dl = b == null ? null : Downloads.i.progress[b.id];
                  final text = b == null ? null : AudioLibrary.i.bookFor(b);
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: dl != null
                                ? PrimaryButton(
                                    'Downloading ${(dl * 100).round()}%',
                                    ghost: true,
                                    icon: LucideIcons.x,
                                    onTap: () => Downloads.i.cancel(b!.id),
                                  )
                                : (b != null && b.offline
                                    ? const PrimaryButton('Downloaded', ghost: true, icon: LucideIcons.checkCheck, onTap: null)
                                    : PrimaryButton(
                                        'Download',
                                        ghost: true,
                                        icon: LucideIcons.download,
                                        onTap: tracks.isEmpty ? null : _download,
                                      )),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: text != null
                                ? PrimaryButton(
                                    'Read along',
                                    ghost: true,
                                    icon: LucideIcons.bookOpen,
                                    onTap: () => readAlong(context, b!, text),
                                  )
                                : PrimaryButton(
                                    _findingText == true
                                        ? 'Finding text…'
                                        : (_findingText == false ? 'No free text' : 'Get the text'),
                                    ghost: true,
                                    icon: LucideIcons.bookOpen,
                                    onTap: _findingText != null || tracks.isEmpty
                                        ? null
                                        : () async {
                                            final b = await _shelve();
                                            if (b != null) _findText(b);
                                          },
                                  ),
                          ),
                        ],
                      ),
                      if (dl != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: LinearProgressIndicator(value: dl < 0 ? null : dl),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 6),
              Center(
                child: Label('Streams until downloaded · text from Project Gutenberg when available', size: 9),
              ),
              if (f.description.isNotEmpty) ...[
                const SectionHeader('01', 'About', padding: EdgeInsets.fromLTRB(0, 26, 0, 10)),
                CollapsibleText(
                  f.description,
                  lines: 5,
                  style: TextStyle(height: 1.5, color: t.ink.withValues(alpha: .85)),
                ),
              ],
              const SectionHeader('02', 'Chapters', padding: EdgeInsets.fromLTRB(0, 26, 0, 6)),
              if (snap.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 1.5)),
                )
              else if (tracks.isEmpty)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        FreeAudio.unreachable
                            ? 'Couldn’t load the chapters. Check your connection.'
                            : 'This item has no playable audio files.',
                        style: TextStyle(color: t.muted),
                      ),
                    ),
                    if (FreeAudio.unreachable)
                      ToolButton(
                        LucideIcons.refreshCw,
                        label: 'Retry',
                        size: 34,
                        onTap: () => setState(() => _tracks = _load()),
                      ),
                  ],
                )
              else
                for (var i = 0; i < tracks.length; i++)
                  InkWell(
                    onTap: _adding ? null : () => _play(track: i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.line))),
                      child: Row(
                        children: [
                          SizedBox(width: 34, child: Label(pad(i + 1), color: t.accent)),
                          Expanded(child: ListenableBuilder(
                            listenable: Listenable.merge([Player.i, AudioLibrary.i]),
                            builder: (context, _) {
                              final shelved = _shelved;
                              final current = shelved != null && Player.i.book?.id == shelved.id && i == shelved.trackIndex;
                              return Text(tracks[i].title, maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: current ? t.accentText : t.textPrimary));
                            },
                          )),
                          if (tracks[i].ms > 0) Flexible(child: Text(fmtClock(Duration(milliseconds: tracks[i].ms)), textAlign: TextAlign.end)),
                          const SizedBox(width: 6),
                          IconButton(tooltip: 'Play chapter ${i + 1}', icon: Icon(LucideIcons.play, size: 20, color: t.muted), onPressed: _adding ? null : () => _play(track: i)),
                          ListenableBuilder(
                            listenable: Listenable.merge([Downloads.i, AudioLibrary.i]),
                            builder: (context, _) {
                              final b = _shelved;
                              if (b != null) return ChapterDownload(book: b, index: i);
                              return IconButton(
                                tooltip: 'Download chapter',
                                icon: Icon(LucideIcons.download, size: 20, color: t.muted),
                                onPressed: () async {
                                  try {
                                    final s = await _shelve();
                                    if (s != null) AudioLibrary.i.downloadTrack(s, i);
                                  } catch (e) {
                                    if (context.mounted) toast(context, '$e');
                                  }
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
