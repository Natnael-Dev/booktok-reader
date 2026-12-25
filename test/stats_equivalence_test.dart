import 'package:flutter_test/flutter_test.dart';
import 'package:booktok/models/annotations.dart';
import 'package:booktok/services/stat_widgets.dart';
import 'support/old_stats_reference.dart';

void main() {
  group('Stats Calculation Equivalence (earlier vs current code)', () {
    final now = DateTime(2026, 11, 9, 14, 30);
    final today = DateTime(2026, 11, 9);

    // Helper to build a session
    ReadingSession makeSession(DateTime start, int seconds) {
      return ReadingSession(
        bookId: 'test_book',
        start: start,
        seconds: seconds,
        words: seconds * 4,
        mode: 'scroll',
      );
    }

    test('Fixture 1: Empty sessions produce identical zero stats', () {
      final sessions = <ReadingSession>[];
      final perDay = <DateTime, int>{};

      final oldStreak = OldStatsReference.computeStreak(perDay, today);
      final oldBest = OldStatsReference.computeBestStreak(perDay);
      final oldWeek = OldStatsReference.computeWeekSeconds(perDay, today);
      final oldHours = OldStatsReference.computePerHour(sessions);
      final oldScope = OldStatsReference.computeScopeStats(sessions, now);

      final newScope = ScopeStats.compute(sessions, now);

      expect(oldStreak, 0);
      expect(oldBest, 0);
      expect(oldWeek, 0);
      expect(oldHours, List<int>.filled(24, 0));
      expect(newScope.today, oldScope.today);
      expect(newScope.week, oldScope.week);
      expect(newScope.total, oldScope.total);
      expect(newScope.streak, oldScope.streak);
    });

    test('Fixture 2: Single session today produces identical values', () {
      final sessions = [makeSession(now.subtract(const Duration(minutes: 30)), 1800)];
      final perDay = {today: 1800};

      final oldStreak = OldStatsReference.computeStreak(perDay, today);
      final oldBest = OldStatsReference.computeBestStreak(perDay);
      final oldWeek = OldStatsReference.computeWeekSeconds(perDay, today);
      final oldScope = OldStatsReference.computeScopeStats(sessions, now);
      final newScope = ScopeStats.compute(sessions, now);

      expect(oldStreak, 1);
      expect(oldBest, 1);
      expect(oldWeek, 1800);
      expect(newScope.today, oldScope.today);
      expect(newScope.week, oldScope.week);
      expect(newScope.total, oldScope.total);
      expect(newScope.streak, oldScope.streak);
    });

    test('Fixture 3: 5 consecutive active days produce identical streak count', () {
      final sessions = <ReadingSession>[];
      final perDay = <DateTime, int>{};

      for (var i = 0; i < 5; i++) {
        final d = today.subtract(Duration(days: i));
        sessions.add(makeSession(d.add(const Duration(hours: 10)), 300));
        perDay[d] = 300;
      }

      final oldStreak = OldStatsReference.computeStreak(perDay, today);
      final oldBest = OldStatsReference.computeBestStreak(perDay);
      final oldWeek = OldStatsReference.computeWeekSeconds(perDay, today);
      final oldScope = OldStatsReference.computeScopeStats(sessions, now);
      final newScope = ScopeStats.compute(sessions, now);

      expect(oldStreak, 5);
      expect(oldBest, 5);
      expect(oldWeek, 1500);
      expect(newScope.today, oldScope.today);
      expect(newScope.week, oldScope.week);
      expect(newScope.total, oldScope.total);
      expect(newScope.streak, oldScope.streak);
    });

    test('Fixture 4: Broken streak with gap produces identical active day counts', () {
      final dToday = today;
      final d2DaysAgo = today.subtract(const Duration(days: 2));
      final d3DaysAgo = today.subtract(const Duration(days: 3));

      final sessions = [
        makeSession(dToday.add(const Duration(hours: 8)), 600),
        makeSession(d2DaysAgo.add(const Duration(hours: 8)), 1200),
        makeSession(d3DaysAgo.add(const Duration(hours: 8)), 1200),
      ];
      final perDay = {
        dToday: 600,
        d2DaysAgo: 1200,
        d3DaysAgo: 1200,
      };

      final oldStreak = OldStatsReference.computeStreak(perDay, today);
      final oldBest = OldStatsReference.computeBestStreak(perDay);
      final oldWeek = OldStatsReference.computeWeekSeconds(perDay, today);
      final oldScope = OldStatsReference.computeScopeStats(sessions, now);
      final newScope = ScopeStats.compute(sessions, now);

      expect(oldStreak, 1);
      expect(oldBest, 2);
      expect(oldWeek, 3000);
      expect(newScope.today, oldScope.today);
      expect(newScope.week, oldScope.week);
      expect(newScope.total, oldScope.total);
      expect(newScope.streak, oldScope.streak);
    });

    test('Fixture 5: Complex 24h spread across multiple days matches per-hour distribution and week totals', () {
      final sessions = [
        makeSession(today.add(const Duration(hours: 1)), 100),
        makeSession(today.add(const Duration(hours: 1)), 50),
        makeSession(today.add(const Duration(hours: 14)), 500),
        makeSession(today.add(const Duration(hours: 23)), 300),
        makeSession(today.subtract(const Duration(days: 1)).add(const Duration(hours: 14)), 800),
        makeSession(today.subtract(const Duration(days: 6)).add(const Duration(hours: 10)), 1200),
      ];

      final oldHours = OldStatsReference.computePerHour(sessions);
      final oldScope = OldStatsReference.computeScopeStats(sessions, now);
      final newScope = ScopeStats.compute(sessions, now);

      // Verify hourly distribution
      expect(oldHours[1], 150);
      expect(oldHours[14], 1300);
      expect(oldHours[23], 300);
      expect(oldHours[10], 1200);

      // Verify ScopeStats equivalence
      expect(newScope.today, oldScope.today);
      expect(newScope.week, oldScope.week);
      expect(newScope.total, oldScope.total);
      expect(newScope.streak, oldScope.streak);
    });
  });
}
