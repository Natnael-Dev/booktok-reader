import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/glass.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/audiobook.dart';
import '../models/book.dart';
import '../services/activity_stats.dart';
import '../services/audio.dart';
import '../services/library.dart';
import '../services/metadata.dart' show BookInfo;
import '../widgets/heatmap_grid.dart';
import '../widgets/home_search.dart';
import 'book_info_screen.dart' show openBookInfo;
import 'discover_screen.dart';
import 'library_screen.dart' show importBooks, openBook;
import 'player_screen.dart' show AudioCover, playAudiobook;
import 'shell.dart' show Shell, shellTab;
import 'stats_screen.dart' show openStats;

// Brand assets (copied from App_icon/ into assets/brand/).
const _appIconAsset = 'assets/brand/app_icon.png';
const _mascotAsset = 'assets/brand/mascot.png';
const _appIconSize = 28.0;
const _mascotSize = 96.0;

// Strings.
const _appName = 'BookTok';
const _tagline = 'Ready for a few pages?';
const _recentlyAddedTitle = 'Recently added';
const _seeAll = 'See all';
const _addFirstTitle = 'Add your first book';
const _addFirstSubtitle = 'Import EPUB, PDF, or audiobooks to start reading.';
const _addBookLabel = 'Add a book';
const _browseLabel = 'Browse free books';
const _alsoInProgressLabel = 'Also in progress';
const _openStatsLabel = 'Open stats';
const _statStreak = 'Streak';
const _statActiveDays = 'Active days';
const _statThisWeek = 'This week';
const _titleReading = 'Currently reading';
const _titleListening = 'Currently listening';
const _resumeReading = 'Resume reading';
const _resumeListening = 'Resume listening';
const _addBooksTooltip = 'Add books';

// Local geometry that has no contract token yet.
const _coverRadius = 8.0;
const _heroCoverWidth = 72.0;
const _heroCoverHeight = 108.0;
const _recentCoverWidth = 112.0;
const _recentCoverHeight = 150.0;
const _recentCarouselHeight = 230.0;
const _maxRecentlyAdded = 10;
const _maxAlsoInProgress = 2;

/// Time-based greeting, with the stored name when there is one.
String homeGreeting(int hour, String userName) {
  final timeStr = hour < 12
      ? 'Good morning'
      : (hour < 17 ? 'Good afternoon' : 'Good evening');
  final name = userName.trim();
  return name.isEmpty ? timeStr : '$timeStr, $name';
}

/// Polymorphic descriptor unifying ebooks and audiobooks.
class InProgressMedia {
  const InProgressMedia({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.coverWidget,
    required this.progress,
    required this.isAudio,
    required this.lastInteractedAt,
    this.timeRemainingText,
    this.rawBook,
    this.rawAudiobook,
  });

  final String id;
  final String title;
  final String subtitle;
  final Widget coverWidget;
  final double progress;
  final bool isAudio;
  final DateTime lastInteractedAt;
  final String? timeRemainingText;
  final Book? rawBook;
  final Audiobook? rawAudiobook;

  factory InProgressMedia.fromBook(Book b) {
    return InProgressMedia(
      id: b.id,
      title: b.title,
      subtitle: b.author,
      coverWidget: Cover(b),
      progress: b.progress,
      isAudio: false,
      lastInteractedAt: b.lastOpenedAt ?? b.addedAt,
      rawBook: b,
    );
  }

  factory InProgressMedia.fromAudiobook(Audiobook a) {
    return InProgressMedia(
      id: a.id,
      title: a.title,
      subtitle: a.author.isNotEmpty ? a.author : a.narrator,
      coverWidget: AudioCover(a, shadow: false, radius: _coverRadius),
      progress: a.progress,
      isAudio: true,
      lastInteractedAt: a.lastPlayedAt ?? a.addedAt,
      timeRemainingText: a.timed
          ? () {
              final remM = (a.totalMs - a.elapsedMs) ~/ 60000;
              final h = remM ~/ 60;
              final m = remM % 60;
              if (h > 0) return '${h}h ${m}m left';
              return '${m}m left';
            }()
          : null,
      rawAudiobook: a,
    );
  }
}

/// Brand row (app icon + wordmark, search, add) and the greeting with the mascot.
class WelcomeHeader extends StatelessWidget {
  const WelcomeHeader({
    super.key,
    required this.userName,
    required this.onSearchQueryChanged,
    required this.onSearchExpandedChanged,
    required this.onImportTap,
    this.mascotAsset = _mascotAsset,
  });

  final String userName;
  final ValueChanged<String> onSearchQueryChanged;
  final ValueChanged<bool> onSearchExpandedChanged;
  final VoidCallback onImportTap;
  final String mascotAsset;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<Tokens>() ?? const Tokens();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Image.asset(
              _appIconAsset,
              width: _appIconSize,
              height: _appIconSize,
              excludeFromSemantics: true,
              errorBuilder: (context, error, stackTrace) => Icon(
                LucideIcons.bookOpen,
                size: _appIconSize,
                color: t.accentText,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _appName,
              style: AppType.title2(color: t.textPrimary).copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            HomeSearchField(
              onQueryChanged: onSearchQueryChanged,
              onExpandedChanged: onSearchExpandedChanged,
            ),
            IconCircleButton(
              key: const Key('home_import_button'),
              icon: LucideIcons.plus,
              color: t.accentText,
              tooltip: _addBooksTooltip,
              onPressed: onImportTap,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    homeGreeting(DateTime.now().hour, userName),
                    style: AppType.display(color: t.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _tagline,
                    style: AppType.subhead(color: t.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              key: const Key('home_mascot_container'),
              width: _mascotSize,
              height: _mascotSize,
              child: Image.asset(
                mascotAsset,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stackTrace) => Icon(
                  LucideIcons.sparkles,
                  color: t.accentText,
                  size: 36,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One soft card with three equal columns: streak, active days, time this week.
class DailyStreakRow extends StatelessWidget {
  const DailyStreakRow({
    super.key,
    required this.streakDays,
    required this.activeDays,
    required this.weekSeconds,
    required this.onTap,
  });

  final int streakDays;
  final int activeDays;
  final int weekSeconds;
  final VoidCallback onTap;

  static String formatHours(int seconds) {
    final m = (seconds / 60).round();
    final h = m ~/ 60;
    final remM = m % 60;
    if (h == 0) return '${remM}m';
    if (remM == 0) return '${h}h';
    return '${h}h ${remM}m';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _openStatsLabel,
      child: GlassCard(
        key: const Key('home_stats_card'),
        onTap: onTap,
        radius: Tokens.radiusCard,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Row(
          children: [
            Expanded(
              child: _StatColumn(
                icon: LucideIcons.flame,
                value: '${streakDays}d',
                label: _statStreak,
              ),
            ),
            Expanded(
              child: _StatColumn(
                icon: LucideIcons.calendar,
                value: '$activeDays',
                label: _statActiveDays,
              ),
            ),
            Expanded(
              child: _StatColumn(
                icon: LucideIcons.clock,
                value: formatHours(weekSeconds),
                label: _statThisWeek,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<Tokens>() ?? const Tokens();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: t.accentText),
        const SizedBox(height: 8),
        Text(
          value,
          style: AppType.title2(color: t.textPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppType.subhead(color: t.textSecondary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

/// Hero card for the most recently opened book or audiobook in progress.
class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({
    super.key,
    required this.item,
    required this.todaySeconds,
    required this.goalMinutes,
    required this.goalProgress,
    required this.onResume,
    required this.onCoverTap,
    this.onGoalTap,
    this.alsoInProgress = const [],
    this.onAlsoInProgressTap,
  });

  final InProgressMedia item;
  final int todaySeconds;
  final int goalMinutes;
  final double goalProgress;
  final VoidCallback onResume;
  final VoidCallback onCoverTap;
  final VoidCallback? onGoalTap;
  final List<InProgressMedia> alsoInProgress;
  final ValueChanged<InProgressMedia>? onAlsoInProgressTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<Tokens>() ?? const Tokens();
    final todayMin = (todaySeconds / 60).round();
    final progressPct = (item.progress * 100).round();

    return GlassCard(
      radius: Tokens.radiusHero,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.isAudio ? _titleListening : _titleReading,
                  style: AppType.subhead(color: t.accentText).copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                key: const Key('home_goal_progress_ring'),
                behavior: HitTestBehavior.opaque,
                onTap: onGoalTap,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ProgressRing(
                      progress: goalProgress,
                      size: 26,
                      strokeWidth: 3.0,
                      color: t.accent,
                      backgroundColor: t.line,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$todayMin / $goalMinutes min today',
                      style: AppType.footnote(color: t.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: onCoverTap,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_coverRadius),
                  child: SizedBox(
                    width: _heroCoverWidth,
                    height: _heroCoverHeight,
                    child: item.coverWidget,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: AppType.headline(color: t.textPrimary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.subtitle,
                      style: AppType.subhead(color: t.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),
                    LinearProgressX(
                      progress: item.progress.clamp(0.0, 1.0),
                      height: 4,
                      color: t.accent,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          '$progressPct% complete',
                          style: AppType.footnote(color: t.textTertiary),
                        ),
                        if (item.timeRemainingText != null) ...[
                          const Spacer(),
                          Flexible(
                            child: Text(
                              item.timeRemainingText!,
                              style: AppType.footnote(color: t.textTertiary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            item.isAudio ? _resumeListening : _resumeReading,
            icon: item.isAudio ? LucideIcons.play : LucideIcons.bookOpen,
            expand: true,
            onTap: onResume,
          ),
          if (alsoInProgress.isNotEmpty) ...[
            const SizedBox(height: 12),
            _AlsoInProgressLinks(
              items: alsoInProgress.take(_maxAlsoInProgress).toList(),
              onTap: onAlsoInProgressTap,
            ),
          ],
        ],
      ),
    );
  }
}

/// Quiet inline text links for other items in progress (not chips).
class _AlsoInProgressLinks extends StatelessWidget {
  const _AlsoInProgressLinks({required this.items, this.onTap});

  final List<InProgressMedia> items;
  final ValueChanged<InProgressMedia>? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<Tokens>() ?? const Tokens();
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(
          '$_alsoInProgressLabel ·',
          style: AppType.footnote(color: t.textTertiary),
        ),
        for (final m in items)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap?.call(m),
            child: Semantics(
              link: true,
              child: Padding(
                // 14 + 16 (footnote line) + 14 = 44 dp tall at 1.0 scale.
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    m.title,
                    style: AppType.footnote(color: t.accentText).copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Section title row with a text link on the right (44 dp target).
class _SectionRow extends StatelessWidget {
  const _SectionRow({required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<Tokens>() ?? const Tokens();
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppType.title2(color: t.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (actionLabel != null)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAction,
            child: Semantics(
              button: true,
              child: Padding(
                // 13 + 18 (subhead line) + 13 = 44 dp tall at 1.0 scale.
                padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
                child: Text(
                  actionLabel!,
                  style: AppType.subhead(color: t.accentText).copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Horizontal carousel of the most recently imported books. No card behind covers.
class RecentlyAddedCarousel extends StatelessWidget {
  const RecentlyAddedCarousel({
    super.key,
    required this.books,
    required this.onSeeAll,
    required this.onBookTap,
  });

  final List<Book> books;
  final VoidCallback onSeeAll;
  final ValueChanged<Book> onBookTap;

  static String _formatLabel(Book b) => b.format.name.toUpperCase();

  @override
  Widget build(BuildContext context) {
    if (books.isEmpty) return const SizedBox.shrink();
    final t = Theme.of(context).extension<Tokens>() ?? const Tokens();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionRow(title: _recentlyAddedTitle, actionLabel: _seeAll, onAction: onSeeAll),
        const SizedBox(height: 8),
        SizedBox(
          height: _recentCarouselHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: math.min(_maxRecentlyAdded, books.length),
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final b = books[index];
              return GestureDetector(
                onTap: () => onBookTap(b),
                child: SizedBox(
                  width: _recentCoverWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(_coverRadius),
                        child: SizedBox(
                          width: _recentCoverWidth,
                          height: _recentCoverHeight,
                          child: Cover(b),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        b.title,
                        style: AppType.subhead(color: t.textPrimary).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _formatLabel(b),
                        style: AppType.footnote(color: t.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// BookTok Home screen.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.scrollController,
  });

  final ScrollController? scrollController;

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  late final ScrollController _scrollController;
  bool _searchExpanded = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController = widget.scrollController ?? ScrollController();
  }

  @override
  void dispose() {
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    super.dispose();
  }

  void scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  List<InProgressMedia> _collectInProgressMedia(List<Book> books, List<Audiobook> audiobooks) {
    final list = <InProgressMedia>[];
    for (final b in books) {
      if (b.progress > 0 && b.progress < 1.0) {
        list.add(InProgressMedia.fromBook(b));
      }
    }
    for (final a in audiobooks) {
      if (a.progress > 0 && a.progress < 1.0) {
        list.add(InProgressMedia.fromAudiobook(a));
      }
    }
    list.sort((a, b) => b.lastInteractedAt.compareTo(a.lastInteractedAt));
    return list;
  }

  InProgressMedia? _findHeroItem(List<Book> books, List<Audiobook> audiobooks) {
    final inProgress = _collectInProgressMedia(books, audiobooks);
    if (inProgress.isNotEmpty) {
      return inProgress.first;
    }
    final all = <InProgressMedia>[
      for (final b in books) InProgressMedia.fromBook(b),
      for (final a in audiobooks) InProgressMedia.fromAudiobook(a),
    ];
    if (all.isEmpty) return null;
    all.sort((a, b) => b.lastInteractedAt.compareTo(a.lastInteractedAt));
    return all.first;
  }

  void _clearSearch() {
    setState(() {
      _searchExpanded = false;
      _searchQuery = '';
    });
  }

  /// Ebooks open their detail page from the hero cover; audiobooks play.
  void _openHeroCover(BuildContext context, InProgressMedia m) {
    final book = m.rawBook;
    if (!m.isAudio && book != null) {
      openBookInfo(context, BookInfo(title: book.title, author: book.author, key: book.id));
    } else {
      _openMedia(context, m);
    }
  }

  void _openMedia(BuildContext context, InProgressMedia m) {
    if (m.isAudio && m.rawAudiobook != null) {
      playAudiobook(context, m.rawAudiobook!);
    } else if (m.rawBook != null) {
      openBook(context, m.rawBook!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<Tokens>() ?? const Tokens();

    return Scaffold(
      backgroundColor: t.bg,
      body: Stack(
        children: [
          const AmbientGlow(),
          SafeArea(
            child: ListenableBuilder(
              listenable: Listenable.merge([
                Library.i,
                AudioLibrary.i,
                Settings.i,
              ]),
              builder: (context, _) {
                final books = Library.i.books;
                final audiobooks = AudioLibrary.i.books;
                final heroItem = _findHeroItem(books, audiobooks);
                final allInProgress = _collectInProgressMedia(books, audiobooks);
                final alsoInProgress = heroItem != null
                    ? allInProgress.where((m) => m.id != heroItem.id).toList()
                    : <InProgressMedia>[];

                final stats = ActivityStats.compute(
                  Library.i.sessions,
                  dailyGoalMinutes: Settings.i.dailyGoalMinutes,
                );
                final contributions = stats.compute12Weeks(DateTime.now());

                final recentlyAdded = List<Book>.from(books)
                  ..sort((a, b) => b.addedAt.compareTo(a.addedAt));

                return Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          SingleChildScrollView(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                WelcomeHeader(
                                  userName: Settings.i.userName,
                                  onSearchQueryChanged: (q) => setState(() => _searchQuery = q),
                                  onSearchExpandedChanged: (expanded) => setState(() => _searchExpanded = expanded),
                                  onImportTap: () => importBooks(context),
                                ),
                                const SizedBox(height: 24),
                                DailyStreakRow(
                                  streakDays: stats.streak,
                                  activeDays: stats.activeDaysCount,
                                  weekSeconds: stats.weekSeconds,
                                  onTap: () => openStats(context),
                                ),
                                const SizedBox(height: 28),
                                if (heroItem != null)
                                  ContinueReadingCard(
                                    item: heroItem,
                                    todaySeconds: stats.todaySeconds,
                                    goalMinutes: Settings.i.dailyGoalMinutes,
                                    goalProgress: stats.goalProgress,
                                    onResume: () => _openMedia(context, heroItem),
                                    onCoverTap: () => _openHeroCover(context, heroItem),
                                    onGoalTap: () => openStats(context),
                                    alsoInProgress: alsoInProgress,
                                    onAlsoInProgressTap: (m) => _openMedia(context, m),
                                  )
                                else
                                  EmptyState(
                                    title: _addFirstTitle,
                                    subtitle: _addFirstSubtitle,
                                    icon: LucideIcons.book,
                                    action: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: double.infinity,
                                          child: PrimaryButton(
                                            _addBookLabel,
                                            icon: LucideIcons.plus,
                                            expand: true,
                                            onTap: () => importBooks(context),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        SizedBox(
                                          width: double.infinity,
                                          child: SecondaryButton(
                                            label: _browseLabel,
                                            onPressed: () => Navigator.of(context).push(
                                              MaterialPageRoute(builder: (_) => const DiscoverScreen()),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 28),
                                HeatmapGrid(
                                  contributions: contributions,
                                  headerAboveCard: true,
                                ),
                                const SizedBox(height: 28),
                                RecentlyAddedCarousel(
                                  books: recentlyAdded,
                                  onSeeAll: () {
                                    shellTab.value = 1;
                                  },
                                  onBookTap: (b) => openBookInfo(
                                    context,
                                    BookInfo(title: b.title, author: b.author, key: b.id),
                                  ),
                                ),
                                if (!Shell.hasShellAncestor(context)) const SizedBox(height: 180),
                              ],
                            ),
                          ),
                          if (_searchExpanded && _searchQuery.trim().isNotEmpty)
                            Positioned.fill(
                              top: 60,
                              child: HomeSearchResultsOverlay(
                                query: _searchQuery,
                                onSelectBook: (b) {
                                  _clearSearch();
                                  openBook(context, b);
                                },
                                onSelectAudiobook: (a) {
                                  _clearSearch();
                                  playAudiobook(context, a);
                                },
                                onSearchOnline: (q) {
                                  _clearSearch();
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const DiscoverScreen()),
                                  );
                                },
                                onDismiss: _clearSearch,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
