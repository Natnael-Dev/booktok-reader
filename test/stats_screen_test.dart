import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/core/ui.dart';
import 'package:booktok/models/annotations.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/models/podcast.dart';
import 'package:booktok/screens/stats_screen.dart';
import 'package:booktok/services/activity_stats.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/services/stats_summary.dart';
import 'package:booktok/services/storage.dart';
import 'package:booktok/widgets/heatmap_grid.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Storage.data = Directory.systemTemp.createTempSync('stats_test');
    await Settings.i.load();
    await Library.i.load();
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      theme: buildTheme(Brightness.dark, Settings.i),
      home: Scaffold(body: child),
    );
  }

  group('Stats & Goals Dashboard Tests', () {
    test('StatsSummary.compute calculates pure domain metrics and preserves streak', () {
      final now = DateTime(2026, 3, 15, 14, 0); // Sunday
      final sessions = [
        ReadingSession(bookId: 'b1', start: DateTime(2026, 3, 15, 10, 0), seconds: 1800, words: 600, mode: 'reading'),
        ReadingSession(bookId: 'b1', start: DateTime(2026, 3, 14, 10, 0), seconds: 1200, words: 400, mode: 'reading'),
        ReadingSession(bookId: 'b1', start: DateTime(2026, 3, 13, 10, 0), seconds: 900, words: 300, mode: 'reading'),
        ReadingSession(bookId: 'a1', start: DateTime(2026, 3, 15, 12, 0), seconds: 1800, words: 0, mode: 'audiobook'),
      ];

      final books = [
        Book(id: 'b1', title: 'Book One', status: ReadStatus.finished, finishedAt: DateTime(2026, 2, 1), path: '/b1.epub', format: BookFormat.epub),
        Book(id: 'b2', title: 'Book Two', status: ReadStatus.reading, path: '/b2.epub', format: BookFormat.epub),
      ];

      final audiobooks = [
        Audiobook(id: 'a1', title: 'Audio One', finished: true, tracks: []),
      ];

      final podcasts = [
        Podcast(
          feedUrl: 'https://example.com/feed.xml',
          title: 'Pod One',
          episodes: [
            Episode(guid: 'ep1', feedUrl: 'https://example.com/feed.xml', title: 'Ep 1', audioUrl: ''),
          ],
        ),
      ];

      final podcastStates = {
        'ep1': EpisodeState(
          episode: podcasts.first.episodes.first,
          played: true,
        ),
      };

      final summary = StatsSummary.compute(
        sessions: sessions,
        books: books,
        audiobooks: audiobooks,
        podcasts: podcasts,
        podcastStates: podcastStates,
        highlightsCount: 5,
        scope: 'all',
        now: now,
      );

      expect(summary.todaySeconds, equals(3600)); // 1800 reading + 1800 audiobook
      expect(summary.currentStreak, equals(3)); // 15th, 14th, 13th
      expect(summary.bestStreak, equals(3));
      expect(summary.activeDays, equals(3));
      expect(summary.booksFinished, equals(1));
      expect(summary.audiobooksFinished, equals(1));
      expect(summary.episodesPlayed, equals(1));
      expect(summary.libraryBooksCount, equals(2));
      expect(summary.audioOnShelfCount, equals(1));
      expect(summary.podcastShowsCount, equals(1));
      expect(summary.highlightsCount, equals(5));
      expect(summary.wordsRead, equals(1300));
      expect(summary.wpm, isNonZero);
    });

    testWidgets('HeatmapGrid renders contributions and responds to taps', (tester) async {
      final now = DateTime(2026, 3, 15);
      final stats = ActivityStats.compute([], now: now);
      final contribs = stats.compute12Weeks(now);
      DailyContribution? tapped;

      await tester.pumpWidget(
        wrap(
          HeatmapGrid(
            contributions: contribs,
            onTapDay: (d) => tapped = d,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HeatmapGrid), findsOneWidget);
      // Tap first cell
      final firstCell = find.byType(GestureDetector).first;
      await tester.tap(firstCell);
      expect(tapped, isNotNull);
    });

    testWidgets('GoalsSheet adjusts daily and yearly goals with 44dp steppers', (tester) async {
      Settings.i.dailyGoalMinutes = 30;
      Settings.i.yearlyGoalBooks = 12;

      await tester.pumpWidget(
        wrap(
          const GoalsSheet(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('30 min'), findsOneWidget);
      expect(find.text('12 books'), findsOneWidget);

      // Tap minus on daily goal (-5 mins)
      final minusIcons = find.byIcon(LucideIcons.minus);
      await tester.tap(minusIcons.first);
      await tester.pumpAndSettle();

      expect(Settings.i.dailyGoalMinutes, equals(25));
      expect(find.text('25 min'), findsOneWidget);

      // Tap plus on yearly goal (+1 book)
      final plusIcons = find.byIcon(LucideIcons.plus);
      await tester.tap(plusIcons.at(1));
      await tester.pumpAndSettle();

      expect(Settings.i.yearlyGoalBooks, equals(13));
      expect(find.text('13 books'), findsOneWidget);
    });

    testWidgets('StatsScreen renders hero card and expands more numbers', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        wrap(
          const StatsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Stats'), findsOneWidget);
      expect(find.text('Total time'), findsOneWidget);
      expect(find.text('Best streak'), findsOneWidget);
      expect(find.text('Time of day'), findsOneWidget);
      expect(find.text('Finished this year'), findsOneWidget);
      expect(find.text('More numbers'), findsOneWidget);

      // Expand more numbers
      await tester.tap(find.text('More numbers'));
      await tester.pumpAndSettle();

      expect(find.text('Avg speed'), findsOneWidget);
      expect(find.text('Library volumes'), findsOneWidget);
      expect(find.text('Audio notes'), findsOneWidget);
    });

    testWidgets('legacy radio session renders in podcasts scope Most listened', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Library.i.sessions.clear();
      Library.i.sessions.add(
        ReadingSession(
          mode: 'radio',
          bookId: 'radio:xyz',
          label: 'Old FM',
          start: DateTime.now().subtract(const Duration(minutes: 30)),
          seconds: 1800,
        ),
      );

      await tester.pumpWidget(
        wrap(
          const StatsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Podcasts scope
      await tester.tap(find.text('Podcasts'));
      await tester.pumpAndSettle();

      expect(find.text('Most listened'), findsOneWidget);
      expect(find.text('Old FM'), findsOneWidget);
    });

    testWidgets('Stats streak, best and week match ActivityStats (the Home source)', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Today has under a minute, so the streak must still run from yesterday back four days.
      final now = DateTime.now();
      Library.i.sessions.clear();
      Library.i.sessions.add(ReadingSession(bookId: 'b1', start: DateTime(now.year, now.month, now.day, 9), seconds: 30));
      for (var back = 1; back <= 4; back++) {
        Library.i.sessions.add(ReadingSession(bookId: 'b1', start: DateTime(now.year, now.month, now.day - back, 9), seconds: 1800));
      }

      final home = ActivityStats.compute(Library.i.sessions, now: now, dailyGoalMinutes: Settings.i.dailyGoalMinutes);
      expect(home.streak, equals(4));
      expect(home.bestStreak, equals(4));

      await tester.pumpWidget(wrap(const StatsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('${home.streak} day streak'), findsOneWidget);
      expect(find.text('Best ${home.bestStreak}'), findsOneWidget);
      expect(find.text('This week ${fmtDuration(home.weekSeconds)}'), findsOneWidget);
    });
  });
}
