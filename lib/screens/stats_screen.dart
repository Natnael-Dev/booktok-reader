import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/glass.dart';
import '../core/icons.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/annotations.dart';
import '../services/activity_stats.dart';
import '../services/audio.dart';
import '../services/library.dart';
import '../services/podcasts.dart';
import '../services/stats_summary.dart';
import '../widgets/heatmap_grid.dart';
import 'goals_sheet.dart';
export 'goals_sheet.dart';
import 'library_screen.dart';
import 'player_screen.dart';
import 'podcasts_view.dart';
import 'usage_section.dart';
import 'widgets_screen.dart';

const _titleStats = 'Stats';
const _scopeValues = ['all', 'books', 'audiobooks', 'podcasts'];
const _scopeLabels = ['All', 'Books', 'Audio', 'Podcasts'];
const _heatmapWeekOptions = [4, 12, 52];
const _heatmapLabels = ['4 weeks', '12 weeks', 'Year'];
const _hourLabels = ['12AM', '6AM', '12PM', '6PM', '12AM'];

void openStats(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StatsScreen()));

/// Time and totals across books, audiobooks and podcasts.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  /// 'all', 'books', 'audiobooks' or 'podcasts'.
  String _scope = 'all';

  /// 4, 12 (default) or 52 weeks. Drives the heatmap and its segmented control.
  int _heatmapWeeks = 12;

  /// Whether 'More numbers' expander is expanded.
  bool _showMoreNumbers = false;

  @override
  Widget build(BuildContext context) {
    return LargeTitleScaffold(
      title: _titleStats,
      leading: IconCircleButton(
        icon: AppIcons.back,
        tooltip: 'Back',
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      actions: [
        IconButton(
          tooltip: 'Home-screen widgets',
          onPressed: () => openStatWidgets(context),
          icon: const Icon(LucideIcons.layoutTemplate),
        ),
      ],
      slivers: [
        ListenableBuilder(
          listenable: Listenable.merge([Library.i, Settings.i, AudioLibrary.i, Podcasts.i]),
          builder: (context, _) => _Body(
            lib: Library.i,
            scope: _scope,
            onScope: (v) => setState(() => _scope = v),
            heatmapWeeks: _heatmapWeeks,
            onSetHeatmapWeeks: (w) => setState(() => _heatmapWeeks = w),
            showMoreNumbers: _showMoreNumbers,
            onToggleMoreNumbers: () => setState(() => _showMoreNumbers = !_showMoreNumbers),
          ),
        ),
      ],
    );
  }
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

class _Body extends StatelessWidget {
  const _Body({
    required this.lib,
    required this.scope,
    required this.onScope,
    required this.heatmapWeeks,
    required this.onSetHeatmapWeeks,
    required this.showMoreNumbers,
    required this.onToggleMoreNumbers,
  });

  final Library lib;
  final String scope;
  final ValueChanged<String> onScope;
  final int heatmapWeeks;
  final ValueChanged<int> onSetHeatmapWeeks;
  final bool showMoreNumbers;
  final VoidCallback onToggleMoreNumbers;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final s = Settings.i;
    final audio = AudioLibrary.i;
    final pods = Podcasts.i;
    final now = DateTime.now();

    final summary = StatsSummary.compute(
      sessions: lib.sessions,
      books: lib.books,
      audiobooks: audio.books,
      podcasts: pods.subscriptions,
      podcastStates: pods.states,
      highlightsCount: lib.highlights.length,
      scope: scope,
      now: now,
    );

    // Today, week and streaks come from ActivityStats, the same function Home uses.
    final activity = ActivityStats.compute(
      lib.sessions,
      now: now,
      dailyGoalMinutes: s.dailyGoalMinutes,
      scope: scope,
    );

    final contributions = () {
      final today = _day(now);
      final dayOfWeekSunday0 = today.weekday % 7;
      final startOfCurrentWeek = DateTime(today.year, today.month, today.day - dayOfWeekSunday0);
      final gridStartDate = DateTime(startOfCurrentWeek.year, startOfCurrentWeek.month, startOfCurrentWeek.day - ((heatmapWeeks - 1) * 7));
      final list = <DailyContribution>[];
      for (var i = 0; i < heatmapWeeks * 7; i++) {
        final date = DateTime(gridStartDate.year, gridStartDate.month, gridStartDate.day + i);
        final secs = activity.perDay[date] ?? 0;
        list.add(DailyContribution(date: date, seconds: secs, level: ActivityStats.levelForSeconds(secs)));
      }
      return list;
    }();

    final perItem = <String, int>{};
    for (final x in lib.sessions.where((x) => isSessionInScope(x, scope))) {
      perItem.update(x.bookId, (v) => v + x.seconds, ifAbsent: () => x.seconds);
    }
    final top = perItem.entries.where((e) => _known(e.key)).toList()..sort((a, b) => b.value.compareTo(a.value));

    final maxHourly = summary.hourlyDistribution.fold(0, math.max);
    final goalSeconds = s.dailyGoalMinutes * 60;
    final goalReached = activity.todaySeconds >= goalSeconds;
    final goalProgress = goalSeconds > 0 ? activity.todaySeconds / goalSeconds : 0.0;
    final minutesLeft = math.max(0, s.dailyGoalMinutes - activity.todaySeconds ~/ 60);

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      sliver: SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Segmented<String>(
              values: _scopeValues,
              labels: _scopeLabels,
              value: scope,
              onChanged: onScope,
            ),
            const SizedBox(height: 16),

            // Hero: today against the daily goal, with streak, best and this week.
            GlassCard(
              radius: Tokens.radiusHero,
              padding: const EdgeInsets.all(20),
              onTap: () => showGoals(context, only: 'daily'),
              child: Row(
                children: [
                  ProgressRing(
                    progress: goalProgress,
                    size: 88,
                    strokeWidth: 8,
                    color: t.accent,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${activity.todaySeconds ~/ 60}',
                            style: AppType.title1(color: t.textPrimary).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                          ),
                          Text('/ ${s.dailyGoalMinutes} min', style: AppType.caption(color: t.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goalReached ? 'Daily goal reached!' : '$minutesLeft min to goal',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: t.textPrimary),
                        ),
                        const SizedBox(height: 8),
                        _InlineStat(icon: LucideIcons.flame, text: '${activity.streak} day streak'),
                        const SizedBox(height: 4),
                        _InlineStat(icon: LucideIcons.trophy, text: 'Best ${activity.bestStreak}'),
                        const SizedBox(height: 4),
                        _InlineStat(icon: LucideIcons.calendar, text: 'This week ${fmtDuration(activity.weekSeconds)}'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // The heatmap's range control: 4 weeks | 12 weeks | Year.
            Segmented<int>(
              values: _heatmapWeekOptions,
              labels: _heatmapLabels,
              value: heatmapWeeks,
              onChanged: onSetHeatmapWeeks,
            ),
            const SizedBox(height: 12),
            HeatmapGrid(title: 'Activity', contributions: contributions),
            const SizedBox(height: 16),

            // Four numbers in one soft card (2 x 2).
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: _statGrid([
                _StatCell(label: 'Total time', value: fmtDuration(summary.totalSeconds), icon: LucideIcons.clock),
                _StatCell(
                  label: scope == 'books' ? 'Books finished' : (scope == 'audiobooks' ? 'Audio finished' : 'Finished items'),
                  value: '${summary.booksFinished + summary.audiobooksFinished}',
                  icon: LucideIcons.bookCheck,
                ),
                _StatCell(label: 'Sessions', value: '${summary.totalSessions}', icon: LucideIcons.headphones),
                _StatCell(
                  label: 'Best streak',
                  value: '${activity.bestStreak} ${activity.bestStreak == 1 ? 'day' : 'days'}',
                  icon: LucideIcons.flame,
                ),
              ]),
            ),
            const SizedBox(height: 16),

            // Time of day: 24 hourly bars.
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Time of day', style: AppType.headline(color: t.textPrimary)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 64,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var h = 0; h < 24; h++)
                          Expanded(
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              height: maxHourly > 0 ? math.max(4.0, (summary.hourlyDistribution[h] / maxHourly) * 64.0) : 4.0,
                              decoration: BoxDecoration(
                                color: summary.hourlyDistribution[h] > 0 ? t.accent : t.thumb,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(Tokens.radiusControl)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final l in _hourLabels) Text(l, style: AppType.caption(color: t.textSecondary)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Plain rows on the page, with chevrons.
            ListRowX(
              title: 'More numbers',
              trailing: Icon(
                showMoreNumbers ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                size: 18,
                color: t.textTertiary,
              ),
              onTap: onToggleMoreNumbers,
              showDivider: true,
            ),
            if (showMoreNumbers) ...[
              const SizedBox(height: 12),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: _statGrid([
                  _StatCell(label: 'Avg speed', value: summary.wpm > 0 ? '${summary.wpm} wpm' : '—', icon: LucideIcons.gauge),
                  _StatCell(label: 'Avg session', value: fmtDuration(summary.avgSessionSeconds), icon: LucideIcons.hourglass),
                  _StatCell(
                    label: 'Words read',
                    value: summary.wordsRead > 9999 ? '${(summary.wordsRead / 1000).toStringAsFixed(1)}k' : '${summary.wordsRead}',
                    icon: LucideIcons.fileText,
                  ),
                  _StatCell(label: 'Highlights', value: '${summary.highlightsCount}', icon: LucideIcons.highlighter),
                  _StatCell(label: 'Library volumes', value: '${summary.libraryBooksCount}', icon: LucideIcons.library),
                  _StatCell(label: 'Audio on shelf', value: '${summary.audioOnShelfCount}', icon: LucideIcons.headphones),
                  _StatCell(label: 'Audio notes', value: '${summary.audioNotesCount}', icon: LucideIcons.fileEdit),
                  _StatCell(label: 'Audio favourites', value: '${summary.audioFavoritesCount}', icon: LucideIcons.heart),
                  _StatCell(label: 'Podcast shows', value: '${summary.podcastShowsCount}', icon: LucideIcons.podcast),
                  _StatCell(label: 'Episodes played', value: '${summary.episodesPlayed}', icon: LucideIcons.checkCheck),
                  _StatCell(label: 'Podcast notes', value: '${summary.podcastNotesCount}', icon: LucideIcons.fileEdit),
                ]),
              ),
            ],
            ListRowX(
              title: 'Finished this year',
              subtitle: summary.finishedThisYear > 0 ? '${summary.finishedThisYear} items finished' : 'Nothing finished yet',
              leading: Icon(LucideIcons.bookCheck, size: 20, color: t.accentText),
              leadingWidth: 32,
              trailing: Icon(LucideIcons.chevronRight, size: 18, color: t.textTertiary),
              onTap: () {
                haptic();
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LibraryScreen()));
              },
              showDivider: true,
            ),
            ListRowX(
              title: 'Goals',
              subtitle: 'Daily and yearly targets',
              leading: Icon(LucideIcons.target, size: 20, color: t.accentText),
              leadingWidth: 32,
              trailing: Icon(LucideIcons.chevronRight, size: 18, color: t.textTertiary),
              onTap: () {
                haptic();
                showGoals(context);
              },
            ),
            const SizedBox(height: 16),

            if (summary.modeDistribution.isNotEmpty) ...[
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scope == 'books' ? 'By reading mode' : 'By media kind',
                      style: AppType.headline(color: t.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: const BorderRadius.all(Radius.circular(4)),
                      child: Row(
                        children: [
                          for (final (i, e) in summary.modeDistribution.entries.indexed)
                            Expanded(
                              flex: math.max(1, e.value),
                              child: Container(
                                height: 14,
                                color: _segmentColor(t, i),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        for (final (i, e) in summary.modeDistribution.entries.indexed)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: _segmentColor(t, i), shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                              Text('${e.key} ${fmtDuration(e.value)}', style: AppType.caption(color: t.textSecondary)),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (scope == 'all' || scope == 'books') const UsageSection(),
            if (top.isNotEmpty) ...[
              const SizedBox(height: 16),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scope == 'all' ? 'Most time' : (scope == 'books' ? 'Most read' : 'Most listened'),
                      style: AppType.headline(color: t.textPrimary),
                    ),
                    const SizedBox(height: 10),
                    for (final e in top.take(6))
                      _TopRow(
                        id: e.key,
                        seconds: e.value,
                        max: top.first.value,
                        sessions: lib.sessions.where((x) => x.bookId == e.key).toList(),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Color _segmentColor(Tokens t, int i) => [t.accent, t.ink, t.muted, t.line][i % 4];

/// Two-column grid of stat cells, built as rows so it works inside a card.
Widget _statGrid(List<Widget> cells) {
  return Column(
    children: [
      for (var i = 0; i < cells.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: cells[i]),
            const SizedBox(width: 16),
            Expanded(child: i + 1 < cells.length ? cells[i + 1] : const SizedBox.shrink()),
          ],
        ),
      ],
    ],
  );
}

bool _known(String id) =>
    Library.i.byId(id) != null ||
    AudioLibrary.i.byId(id) != null ||
    id.startsWith('pod:') ||
    id.startsWith('radio:');

class _InlineStat extends StatelessWidget {
  const _InlineStat({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Row(
      children: [
        Icon(icon, size: 15, color: t.accentText),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: AppType.subhead(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: t.accentText),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: AppType.title1(color: t.textPrimary).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppType.footnote(color: t.textSecondary)),
      ],
    );
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow({required this.id, required this.seconds, required this.max, required this.sessions});
  final String id;
  final int seconds;
  final int max;
  final List<ReadingSession> sessions;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final book = Library.i.byId(id);
    final audio = AudioLibrary.i.byId(id);
    final feed = id.startsWith('pod:') ? id.substring(4) : null;
    final show = feed == null ? null : Podcasts.i.cached(feed);
    final title = book?.title ?? audio?.title ?? show?.title ?? sessions.last.label ?? 'Podcast';
    final words = sessions.fold(0, (a, s) => a + s.words);
    final wpm = book != null && seconds > 60 ? (words / (seconds / 60)).round() : 0;
    final detail = [
      fmtDuration(seconds),
      '${sessions.length} sessions',
      if (wpm > 0) '$wpm wpm',
      if (book != null) '${(book.progress * 100).round()}%',
      if (audio != null) '${(audio.progress * 100).round()}%',
    ].join(' · ');

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (book != null) {
          openDetail(context, book);
        } else if (audio != null) {
          playAudiobook(context, audio);
        } else if (feed != null && feed.startsWith('http')) {
          openPodcast(context, feedUrl: feed);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.subhead(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  fmtDuration(seconds),
                  style: AppType.subhead(color: t.accentText).copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(detail, style: AppType.caption(color: t.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
