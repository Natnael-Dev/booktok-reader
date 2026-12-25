import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'podcasts_widgets.dart';

import '../core/net_image.dart';
import '../core/search_box.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/podcast.dart';
import '../services/api_cache.dart';
import '../services/audio.dart';
import '../services/downloads.dart';
import '../services/folders.dart';
import '../services/library.dart';
import '../services/podcasts.dart';
import 'downloads_screen.dart';
import 'folders_screen.dart';
import 'marks.dart';
import 'player_screen.dart';
import 'recently_added.dart';
import '../services/fyp.dart';

/// Copy for the Podcasts tab.
class _Copy {
  static const title = 'Podcasts';
  static const collections = 'Collections';
  static const downloads = 'Downloads';
  static const addByRss = 'Add by RSS link';
  static const searchHint = 'Search podcasts';
  static const searching = 'Searching…';
  static const followHint = 'Follow shows to see them here';
  static const forYou = 'For you';
  static const tune = 'Tune';
  static const noShows = 'No shows found';
  static const searchGuidance = 'Try another name, or add a show by RSS link.';
  static const unreachable = 'Couldn’t reach the podcast directory. Check your connection.';
  static const feedUnreadable = 'This feed couldn’t be read. It may not be a valid podcast feed.';
  static const offlineTitle = 'You are offline';
  static const emptyFypTitle = 'No suggestions yet';
  static const emptyFypSubtitle = 'Search above for a show, or add one by RSS link.';
  static const retry = 'Try again';
}

String fmtDate(DateTime? d) {
  if (d == null) return '';
  final now = DateTime.now();
  final days = DateTime(now.year, now.month, now.day).difference(DateTime(d.year, d.month, d.day)).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  if (days < 7) return '${days}d ago';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]}${d.year == now.year ? '' : ' ${d.year}'}';
}

/// Square show artwork.
class PodcastArt extends StatelessWidget {
  const PodcastArt(this.url, {super.key, required this.title, this.radius});
  final String? url;
  final String title;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final fallback = Container(
      color: t.raised,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: Text(title, maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(color: t.muted, fontSize: 11, fontWeight: FontWeight.w600)),
    );
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius ?? (t.zen ? 12 : t.radius + 2)), border: t.zen ? null : Border.all(color: t.line)),
        child: url == null ? fallback : NetImage(url!, fallback: fallback),
      ),
    );
  }
}

Future<void> openPodcast(BuildContext context, {String? feedUrl, PodcastHit? hit}) async {
  var url = feedUrl;
  if (url == null && hit != null) {
    url = await Podcasts.i.feedFor(hit);
    if (url == null) {
      if (context.mounted) toast(context, 'This show has no public feed');
      return;
    }
  }
  if (url == null || !context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => PodcastScreen(feedUrl: url!, hit: hit)));
}

/// The Podcasts tab: your shows, shortcuts to episode lists, explore and search.
class PodcastsScreen extends StatefulWidget {
  const PodcastsScreen({super.key});

  @override
  State<PodcastsScreen> createState() => _PodcastsScreenState();
}

class _PodcastsScreenState extends State<PodcastsScreen> with WidgetsBindingObserver {
  final _q = TextEditingController();
  List<PodcastHit>? _results;
  late Future<List<PodcastHit>> _fypFuture;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fypFuture = FypService.i.getRecommendations();
    WidgetsBinding.instance.addPostFrameCallback((_) => Podcasts.i.refreshAll());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) Podcasts.i.refreshAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _q.dispose();
    super.dispose();
  }

  void _loadFyp({bool force = false}) {
    setState(() {
      _fypFuture = FypService.i.getRecommendations(forceRefresh: force);
    });
  }

  Future<void> _search() async {
    final q = _q.text.trim();
    if (q.isEmpty) return setState(() => _results = null);
    Podcasts.i.unreachable = false;
    setState(() => _searching = true);
    final r = await Podcasts.i.search(q);
    if (mounted) {
      setState(() {
        _results = r;
        _searching = false;
      });
    }
  }

  Future<void> _refresh() => ApiCache.fresh(() async {
        await Podcasts.i.refreshAll();
        if (_results != null) await _search();
        _loadFyp(force: true);
        await _fypFuture;
      });

  Future<void> _addUrl() async {
    final url = await promptText(context, title: 'Add by RSS link', hint: 'https://example.com/feed.xml');
    if (url == null || url.trim().isEmpty || !mounted) return;
    toast(context, 'Reading feed…');
    final pod = await Podcasts.i.addByUrl(url);
    if (!mounted) return;
    if (pod == null) return toast(context, 'That link is not a podcast feed');
    toast(context, 'Subscribed to ${pod.title}');
    _loadFyp(force: true);
  }

  void _openTuneSheet(BuildContext context) {
    showSheet<void>(
      context,
      builder: (_) => TuneFeedSheet(
        selectedTopics: Settings.i.fypTopics,
        onApply: (topics) {
          Settings.i.fypTopics = topics;
          _loadFyp(force: true);
        },
      ),
    );
  }


  Future<void> _toggleFollow(PodcastHit hit) async {
    if (hit.feedUrl != null && Podcasts.i.subscribed(hit.feedUrl!)) {
      Podcasts.i.unsubscribe(hit.feedUrl!);
      return;
    }
    final feedUrl = hit.feedUrl ?? await Podcasts.i.feedFor(hit);
    if (feedUrl == null) {
      if (mounted) toast(context, 'Unable to locate podcast feed');
      return;
    }
    final podcast = await Podcasts.i.feed(feedUrl);
    if (podcast != null) {
      Podcasts.i.subscribe(podcast);
    }
  }

  Future<void> _playLatestEpisode(PodcastHit hit) async {
    final feedUrl = hit.feedUrl ?? await Podcasts.i.feedFor(hit);
    if (feedUrl == null) {
      if (mounted) toast(context, 'Unable to locate podcast feed');
      return;
    }
    final podcast = await Podcasts.i.feed(feedUrl);
    if (podcast != null && podcast.episodes.isNotEmpty) {
      await Podcasts.i.play(podcast.episodes.first);
    } else {
      if (mounted) toast(context, 'No playable episodes found');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Podcasts.i, Downloads.i, Library.i]),
      builder: (context, _) {
        final t = Tokens.of(context);
        final searchMode = _results != null || _searching;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: LargeTitleScaffold(
            title: _Copy.title,
            actions: [
              IconCircleButton(
                icon: LucideIcons.folder,
                tooltip: _Copy.collections,
                onPressed: () => openFolders(context, FolderKind.podcasts),
              ),
              IconCircleButton(
                icon: LucideIcons.download,
                tooltip: _Copy.downloads,
                onPressed: () => openDownloads(context),
              ),
              IconCircleButton(
                icon: LucideIcons.rss,
                color: t.accentText,
                tooltip: _Copy.addByRss,
                onPressed: _addUrl,
              ),
            ],
            slivers: [
              SliverToBoxAdapter(child: _searchField()),
              if (searchMode)
                ..._searchResults(context)
              else ...[
                SliverToBoxAdapter(child: _followingSection(context)),
                const SliverToBoxAdapter(child: RecentlyAdded(kinds: {AddedKind.show})),
                if (Podcasts.i.latest.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 28),
                      child: NewEpisodesSection(
                        episodes: Podcasts.i.latest,
                        onPlay: (ep) => Podcasts.i.play(ep),
                        onOpenEpisode: (ep) => openPodcast(context, feedUrl: ep.feedUrl),
                      ),
                    ),
                  ),
                ..._forYouSection(context),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _searchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: SearchBox(
        historyKey: 'podcasts',
        controller: _q,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _search(),
        onChanged: (v) => setState(() {
          if (v.isEmpty) _results = null;
        }),
        decoration: InputDecoration(
          hintText: _Copy.searchHint,
          prefixIcon: const Icon(LucideIcons.search, size: 18),
          suffixIcon: _q.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () => setState(() {
                    _q.clear();
                    _results = null;
                  }),
                ),
        ),
      ),
    );
  }

  /// Following rail, or a one-line hint when nothing is followed.
  Widget _followingSection(BuildContext context) {
    final t = Tokens.of(context);
    final shows = Podcasts.i.subscriptions;
    if (shows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
        child: Text(_Copy.followHint, style: AppType.subhead(color: t.textSecondary)),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: FollowingShowsRail(
        shows: shows,
        onOpenShow: (s) => openPodcast(context, feedUrl: s.feedUrl),
        onLongPressShow: (s) {
          haptic(true);
          showShowMenu(context, s);
        },
      ),
    );
  }

  List<Widget> _searchResults(BuildContext context) {
    final r = _results ?? const <PodcastHit>[];
    return [
      SliverToBoxAdapter(
        child: SectionHeader(
          '',
          _searching ? _Copy.searching : 'Shows · ${r.length}',
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
        ),
      ),
      if (_searching)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator(strokeWidth: 1.5)),
          ),
        )
      else if (r.isEmpty)
        SliverToBoxAdapter(
          child: EmptyState(
            icon: LucideIcons.search,
            title: _Copy.noShows,
            subtitle: Podcasts.i.unreachable ? _Copy.unreachable : _Copy.searchGuidance,
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.list(
            children: [for (final h in r) _ShowRow(hit: h)],
          ),
        ),
    ];
  }

  List<Widget> _forYouSection(BuildContext context) {
    final t = Tokens.of(context);
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 12, 8),
          child: Row(
            children: [
              Expanded(child: Text(_Copy.forYou, style: AppType.title2(color: t.textPrimary))),
              _TuneButton(onTap: () => _openTuneSheet(context)),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: FutureBuilder<List<PodcastHit>>(
          future: _fypFuture,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator(strokeWidth: 1.5)),
              );
            }
            final list = snap.data ?? const <PodcastHit>[];
            if (list.isEmpty) {
              return EmptyState(
                icon: LucideIcons.radio,
                title: Podcasts.i.unreachable ? _Copy.offlineTitle : _Copy.emptyFypTitle,
                subtitle: _Copy.emptyFypSubtitle,
                action: SecondaryButton(
                  label: _Copy.retry,
                  icon: LucideIcons.rotateCw,
                  onPressed: () => _loadFyp(force: true),
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  for (var i = 0; i < list.length; i++) ...[
                    if (i > 0) Divider(height: 1, thickness: 1, color: t.line, indent: 68),
                    FypFeedCard(
                      hit: list[i],
                      isFollowing: list[i].feedUrl != null && Podcasts.i.subscribed(list[i].feedUrl!),
                      onToggleFollow: () => _toggleFollow(list[i]),
                      onPlayLatest: () => _playLatestEpisode(list[i]),
                      onTap: () => openPodcast(context, hit: list[i]),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    ];
  }
}

/// Text "Tune" button with a sliders icon, in the accent text colour.
class _TuneButton extends StatelessWidget {
  const _TuneButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Semantics(
      button: true,
      label: _Copy.tune,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Center(
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.slidersHorizontal, size: 18, color: t.accentText),
                const SizedBox(width: 6),
                Text(_Copy.tune, style: AppType.callout(color: t.accentText).copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ShowTile extends StatelessWidget {
  const ShowTile({super.key, required this.show, this.width = 96});
  final Podcast show;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final pods = Podcasts.i;
    final unplayed = show.episodes.take(10).where((e) => pods.stage(e) == 'unplayed').length;
    final fav = pods.showMark(show.feedUrl).favorite;
    return GestureDetector(
      onTap: () => openPodcast(context, feedUrl: show.feedUrl),
      onLongPress: () {
        haptic(true);
        showShowMenu(context, show);
      },
      child: SizedBox(
        width: width,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            PodcastArt(show.imageUrl, title: show.title),
            if (unplayed > 0)
              Positioned(
                right: 4,
                top: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: t.accent, borderRadius: BorderRadius.circular(6)),
                  child: Text('$unplayed', style: TextStyle(color: t.onAccent, fontSize: 10.5, fontWeight: FontWeight.w700)),
                ),
              ),
            if (fav) Positioned(left: 5, top: 5, child: Icon(LucideIcons.heart, size: 14, color: t.accent)),
          ]),
          const SizedBox(height: 6),
          Text(show.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.15)),
        ]),
      ),
    );
  }
}

/// Rate, favourite, take notes, file in collections, share or follow/unfollow.
Future<void> showPodcastMoreSheet(BuildContext context, Podcast show) {
  return showSheet(context, builder: (ctx) {
    return ListenableBuilder(
      listenable: Podcasts.i,
      builder: (ctx, _) {
        final pods = Podcasts.i;
        final subbed = pods.subscribed(show.feedUrl);
        final t = Tokens.of(ctx);
        Widget item(IconData icon, String title, VoidCallback onTap, {Color? color}) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon, size: 20, color: color ?? t.ink),
              title: Text(title, style: TextStyle(color: color ?? t.ink, fontWeight: FontWeight.w500)),
              onTap: () {
                haptic();
                onTap();
              },
            );
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              SizedBox(width: 52, child: PodcastArt(show.imageUrl, title: show.title)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(show.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  if (show.author.isNotEmpty) Text(show.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.muted, fontSize: 12)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            MarksBar(
              mark: pods.showMark(show.feedUrl),
              title: show.title,
              changed: pods.marksChanged,
              folders: () => pods.foldersOf(show.feedUrl),
              onFolder: (id) => pods.toggleFolder(show.feedUrl, id),
            ),
            const SizedBox(height: 10),
            item(
              subbed ? LucideIcons.check : LucideIcons.plus,
              subbed ? 'Following' : 'Follow show',
              () => subbed ? pods.unsubscribe(show.feedUrl) : pods.subscribe(show),
            ),
            item(
              LucideIcons.checkCheck,
              'Mark all as played',
              () {
                for (final e in show.episodes) {
                  pods.setPlayed(e, true);
                }
                Navigator.pop(ctx);
              },
            ),
          ]),
        );
      },
    );
  });
}

Future<void> showShowMenu(BuildContext context, Podcast show) => showPodcastMoreSheet(context, show);

/// A plain list of episodes on its own page.
void openEpisodes(BuildContext context, String title, List<Episode> Function() episodes, {bool showShow = false}) {
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => Scaffold(
      appBar: AppBar(title: AppTitle(title)),
      bottomNavigationBar: const PagePlayer(),
      body: ListenableBuilder(
        listenable: Listenable.merge([Podcasts.i, Player.i, Downloads.i]),
        builder: (context, _) {
          final list = episodes();
          if (list.isEmpty) return Center(child: Text('All caught up.', style: TextStyle(color: Tokens.of(context).muted)));
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            itemCount: list.length,
            itemBuilder: (_, i) => EpisodeRow(episode: list[i], showShow: showShow),
          );
        },
      ),
    ),
  ));
}

class _ShowRow extends StatelessWidget {
  const _ShowRow({required this.hit});
  final PodcastHit hit;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final subbed = hit.feedUrl != null && Podcasts.i.subscribed(hit.feedUrl!);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openPodcast(context, hit: hit),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          SizedBox(width: 60, child: PodcastArt(hit.artwork, title: hit.title)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(hit.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(hit.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.muted, fontSize: 12.5)),
              const SizedBox(height: 3),
              Label([if (hit.genre.isNotEmpty) hit.genre, if (hit.episodes > 0) '${hit.episodes} episodes', if (subbed) 'Following'].join(' · '), size: 9),
            ]),
          ),
          Icon(LucideIcons.chevronRight, color: t.muted),
        ]),
      ),
    );
  }
}

/// One show: header, follow/unfollow, and its episodes.
class PodcastScreen extends StatefulWidget {
  const PodcastScreen({super.key, required this.feedUrl, this.hit, this.loadFeed});
  final String feedUrl;
  final PodcastHit? hit;
  final Future<Podcast?> Function()? loadFeed;

  @override
  State<PodcastScreen> createState() => _PodcastScreenState();
}

class _PodcastScreenState extends State<PodcastScreen> {
  late Future<Podcast?> _feed = _load();
  bool _oldest = false;
  String _filter = 'all';
  String _query = '';

  Future<Podcast?> _load() {
    if (widget.loadFeed != null) return widget.loadFeed!();
    Podcasts.i.unreachable = false;
    return Podcasts.i.feed(widget.feedUrl, refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(leading: IconButton(tooltip: 'Back', icon: const Icon(LucideIcons.chevronLeft),
        onPressed: () => Navigator.of(context).maybePop())),
      bottomNavigationBar: const PagePlayer(),
      body: FutureBuilder<Podcast?>(future: _feed, initialData: Podcasts.i.cached(widget.feedUrl),
        builder: (context, snap) {
          final pod = snap.data;
          if (pod == null) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
              mainAxisSize: MainAxisSize.min, children: [
              Text(Podcasts.i.unreachable ? 'Couldn’t load this show. Check your connection.' : _Copy.feedUnreadable,
                textAlign: TextAlign.center),
              TextButton(onPressed: () => setState(() { _feed = _load(); }), child: const Text('Retry')),
            ])));
          }
          return ListenableBuilder(listenable: Listenable.merge([Podcasts.i, Player.i, Downloads.i]),
            builder: (context, _) {
              final subbed = Podcasts.i.subscribed(pod.feedUrl);
              final sorted = _oldest ? pod.episodes.reversed : pod.episodes;
              final query = _query.trim().toLowerCase();
              final eps = sorted.where((e) =>
                (_filter == 'all' || (_filter == 'downloaded' ? Podcasts.i.isDownloaded(e) : Podcasts.i.stage(e) == _filter)) &&
                (query.isEmpty || e.title.toLowerCase().contains(query) || e.description.toLowerCase().contains(query))).toList();
              int count(String stage) => pod.episodes.where((e) => Podcasts.i.stage(e) == stage).length;
              return RefreshIndicator(onRefresh: () => ApiCache.fresh(() async {
                setState(() { _feed = _load(); });
                await _feed;
              }), child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
                SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 120, height: 120, child: PodcastArt(pod.imageUrl ?? widget.hit?.artwork, title: pod.title, radius: 16)),
                    const SizedBox(width: 16),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(pod.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                      if (pod.author.isNotEmpty) Text(pod.author, style: TextStyle(fontSize: 15, color: t.textSecondary)),
                      const SizedBox(height: 8),
                      Text('${pod.episodes.length} episodes', style: TextStyle(fontSize: 13, color: t.textSecondary)),
                    ])),
                  ]),
                  const SizedBox(height: 16),
                  PrimaryButton(subbed ? 'Following' : 'Follow', ghost: subbed,
                    expand: true, icon: subbed ? LucideIcons.check : LucideIcons.plus,
                    onTap: () => subbed ? Podcasts.i.unsubscribe(pod.feedUrl) : Podcasts.i.subscribe(pod)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    if (pod.episodes.isNotEmpty) IconButton(tooltip: 'Play latest', icon: const Icon(LucideIcons.play),
                      onPressed: () => playEpisode(context, pod.episodes.first)),
                    IconButton(tooltip: 'More options', icon: const Icon(LucideIcons.ellipsis),
                      onPressed: () => showPodcastMoreSheet(context, pod)),
                    SecondaryButton(label: 'Notes', icon: LucideIcons.penLine,
                      onPressed: () => showNotes(context, title: pod.title, mark: Podcasts.i.showMark(pod.feedUrl), changed: Podcasts.i.marksChanged)),
                  ]),
                  if (pod.description.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    CollapsibleText(pod.description, lines: 4, style: TextStyle(fontSize: 15, color: t.textSecondary)),
                  ],
                  if (pod.categories.isNotEmpty) ...[
                    const SizedBox(height: 10), Tag(pod.categories.first),
                  ],
                  const SizedBox(height: 20),
                  Text('Episodes', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: t.textPrimary)),
                  TextButton(onPressed: () => setState(() => _oldest = !_oldest),
                    child: Text(_oldest ? 'Oldest first' : 'Newest first')),
                  TextField(decoration: const InputDecoration(hintText: 'Search episodes'),
                    onChanged: (value) => setState(() => _query = value)),
                  const SizedBox(height: 12),
                  SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(
                    width: 600 * MediaQuery.textScalerOf(context).scale(1),
                    child: SegmentedX<String>(values: const ['all', 'unplayed', 'started', 'played'],
                      labels: ['All ${pod.episodes.length}', 'Unplayed ${count('unplayed')}', 'In progress ${count('started')}', 'Played ${count('played')}'],
                      value: _filter, onChanged: (value) => setState(() => _filter = value)))),
                  if (pod.episodes.any(Podcasts.i.isDownloaded))
                    TextButton(onPressed: () => setState(() => _filter = _filter == 'downloaded' ? 'all' : 'downloaded'),
                      child: Text(_filter == 'downloaded' ? 'Show all episodes' : 'Downloaded episodes')),
                  if (eps.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('No episodes in this view.')),
                ]))),
                SliverPadding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  sliver: SliverList.builder(itemCount: eps.length, itemBuilder: (_, i) => EpisodeRow(episode: eps[i], podcast: pod))),
              ]));
            });
        }),
    );
  }
}

/// An episode with play, download and more.
class EpisodeRow extends StatelessWidget {
  const EpisodeRow({
    super.key,
    required this.episode,
    this.podcast,
    this.showShow = false,
    this.onTap,
    this.onPlayToggle,
    this.onDownloadTap,
    this.onLongPress,
  });

  final Episode episode;
  final Podcast? podcast;
  final bool showShow;
  final VoidCallback? onTap;
  final VoidCallback? onPlayToggle;
  final VoidCallback? onDownloadTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final pods = Podcasts.i;
    final e = episode;
    final played = pods.played(e);
    final prog = pods.progressOf(e);
    final current = pods.isCurrent(e);
    final playing = pods.isPlaying(e);
    final dl = Downloads.i.progress[e.guid];
    final isDownloaded = pods.isDownloaded(e);
    final meta = [
      fmtDate(e.published),
      if (e.durationMs > 0)
        prog > 0 && !played
            ? '${fmtDuration((e.durationMs * (1 - prog) / 1000).round())} left'
            : fmtDuration(e.durationMs ~/ 1000),
      if (isDownloaded) 'Downloaded',
      if (pods.queued(e)) 'Queued',
    ].where((s) => s.isNotEmpty).join(' · ');

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap ?? () => showEpisode(context, e, podcast: podcast),
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        // borderless per spec
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (showShow) ...[
            SizedBox(width: 52, child: PodcastArt(e.art, title: e.podcastTitle)),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Opacity(
              opacity: played ? .55 : 1.0,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (showShow) Label(e.podcastTitle, size: 9, color: t.accent),
                Text(
                  e.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: current ? t.accent : t.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Row(children: [
                  if (played)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Icon(LucideIcons.check, size: 13, color: t.muted),
                    ),
                  Expanded(child: Label(meta, size: 9)),
                ]),
                if (prog > 0 && !played)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(value: prog, minHeight: 3),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(width: 6),
          if (dl != null)
            SizedBox(
              width: 40,
              height: 40,
              child: GestureDetector(
                onTap: onDownloadTap ?? () => Downloads.i.cancel(e.guid),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: CircularProgressIndicator(strokeWidth: 2, value: dl < 0 ? null : dl),
                ),
              ),
            )
          else if (isDownloaded)
            ToolButton(
              LucideIcons.check,
              size: 40,
              active: true,
              tooltip: 'Downloaded (tap to remove)',
              onTap: onDownloadTap ?? () => pods.removeDownload(e),
            )
          else
            ToolButton(
              LucideIcons.arrowDownToLine,
              size: 40,
              tooltip: 'Download',
              onTap: onDownloadTap ?? () => pods.download(e),
            ),
          const SizedBox(width: 4),
          IconCircleButton(
            icon: playing ? LucideIcons.pause : LucideIcons.play,
            size: 44,
            iconSize: 18,
            color: current ? t.accent : null,
            tooltip: playing ? 'Pause' : 'Play',
            onPressed: onPlayToggle ?? () => playEpisode(context, e),
          ),
        ]),
      ),
    );
  }
}

/// Episode details and every action on it.
Future<void> showEpisode(BuildContext context, Episode e, {Podcast? podcast}) {
  return showSheet(context, builder: (ctx) {
    final t = Tokens.of(ctx);
    return ListenableBuilder(
      listenable: Listenable.merge([Podcasts.i, Player.i, Downloads.i]),
      builder: (ctx, _) {
        final pods = Podcasts.i;
        final played = pods.played(e);
        final dl = Downloads.i.progress[e.guid];
        Widget row(IconData i, String l, VoidCallback f) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(i, size: 20, color: t.ink),
              title: Text(l, style: TextStyle(color: t.ink, fontWeight: FontWeight.w500)),
              onTap: () {
                haptic();
                f();
              },
            );
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 64, child: PodcastArt(e.art, title: e.podcastTitle)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Label(e.podcastTitle, color: t.accent, size: 9.5),
                  const SizedBox(height: 4),
                  Text(e.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.2)),
                  const SizedBox(height: 4),
                  Label([fmtDate(e.published), if (e.durationMs > 0) fmtDuration(e.durationMs ~/ 1000)].where((s) => s.isNotEmpty).join(' · '), size: 9),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: PrimaryButton(pods.isPlaying(e) ? 'Pause' : (pods.progressOf(e) > 0 && !played ? 'Resume' : 'Play'), icon: pods.isPlaying(e) ? LucideIcons.pause : LucideIcons.play, onTap: () {
                  // Starting one leaves this sheet for the full player.
                  if (!pods.isCurrent(e) && Settings.i.openPlayerOnPlay) Navigator.pop(ctx);
                  playEpisode(context, e);
                }),
              ),
              const SizedBox(width: 10),
              ToolButton(
                dl != null ? LucideIcons.x : (pods.isDownloaded(e) ? LucideIcons.check : LucideIcons.arrowDownToLine),
                size: 48,
                active: pods.isDownloaded(e),
                tooltip: dl != null ? 'Cancel download' : (pods.isDownloaded(e) ? 'Remove download' : 'Download'),
                onTap: () {
                  if (dl != null) return Downloads.i.cancel(e.guid);
                  pods.isDownloaded(e) ? pods.removeDownload(e) : pods.download(e);
                },
              ),
            ]),
            if (dl != null) Padding(padding: const EdgeInsets.only(top: 8), child: LinearProgressIndicator(value: dl < 0 ? null : dl)),
            const SizedBox(height: 14),
            MarksBar(
              mark: pods.episodeMark(e),
              title: e.title,
              changed: pods.marksChanged,
              here: () => (track: 0, ms: pods.isCurrent(e) ? Player.i.position.inMilliseconds : (pods.states[e.guid]?.posMs ?? 0)),
              onSeek: (n) async {
                if (!pods.isCurrent(e)) await pods.play(e);
                await Player.i.seek(Duration(milliseconds: n.ms));
              },
            ),
            const SizedBox(height: 8),
            row(LucideIcons.play, 'Play next', () {
              pods.enqueue(e, next: true);
              toast(ctx, 'Plays next');
            }),
            row(pods.queued(e) ? LucideIcons.listMinus : LucideIcons.listPlus, pods.queued(e) ? 'Remove from queue' : 'Add to queue', () {
              pods.queued(e) ? pods.dequeue(e) : pods.enqueue(e);
            }),
            row(played ? LucideIcons.rotateCcw : LucideIcons.check, played ? 'Mark as unplayed' : 'Mark as played', () => pods.setPlayed(e, !played)),
            if (podcast != null) row(LucideIcons.checkCheck, 'Mark older as played', () {
              pods.markOlderPlayed(podcast, e);
              Navigator.pop(ctx);
            }),
            if (podcast == null) row(LucideIcons.podcast, 'Go to show', () {
              Navigator.pop(ctx);
              openPodcast(context, feedUrl: e.feedUrl);
            }),
            if (e.description.isNotEmpty) ...[
              const SectionHeader('', 'Show notes', padding: EdgeInsets.fromLTRB(0, 14, 0, 8)),
              CollapsibleText(e.description, lines: 8, style: TextStyle(height: 1.5, color: t.ink.withValues(alpha: .85))),
            ],
          ]),
        );
      },
    );
  });
}

/// The episode queue, reorderable.
Future<void> showQueue(BuildContext context) {
  return showSheet(context, scroll: false, builder: (ctx) {
    final t = Tokens.of(ctx);
    return ListenableBuilder(
      listenable: Podcasts.i,
      builder: (ctx, _) {
        final q = Podcasts.i.queue;
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
            child: Row(children: [
              Expanded(child: Label('Up next · ${q.length}', color: t.accent)),
              if (q.isNotEmpty) TextButton(onPressed: Podcasts.i.clearQueue, child: Label('Clear', color: t.muted)),
            ]),
          ),
          if (q.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text('Nothing queued. Add episodes from their menu.', style: TextStyle(color: t.muted))),
          Flexible(
            child: ReorderableListView.builder(
              shrinkWrap: true,
              buildDefaultDragHandles: false,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              itemCount: q.length,
              onReorderItem: Podcasts.i.reorderQueue,
              itemBuilder: (_, i) => Row(key: ValueKey(q[i].guid), children: [
                Expanded(child: EpisodeRow(episode: q[i], showShow: true)),
                ReorderableDragStartListener(index: i, child: Padding(padding: const EdgeInsets.all(8), child: Icon(LucideIcons.gripVertical, color: t.muted))),
              ]),
            ),
          ),
        ]);
      },
    );
  });
}
