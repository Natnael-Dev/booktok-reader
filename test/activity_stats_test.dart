import 'package:flutter_test/flutter_test.dart';
import 'package:booktok/models/annotations.dart';
import 'package:booktok/services/activity_stats.dart';
import 'package:booktok/services/stat_widgets.dart';

void main() {
  group('ActivityStats equivalence with legacy ScopeStats', () {
    test('produces identical today, week, total, and streak on fixture sessions', () {
      final now = DateTime(2026, 11, 7, 15, 0); // Saturday
      final sessions = [
        // Today: 25 mins
        ReadingSession(bookId: 'b1', start: DateTime(2026, 11, 7, 10, 0), seconds: 1500),
        // Yesterday: 45 mins
        ReadingSession(bookId: 'b1', start: DateTime(2026, 11, 6, 20, 0), seconds: 2700),
        // 2 days ago: 10 mins
        ReadingSession(bookId: 'b2', start: DateTime(2026, 11, 5, 9, 0), seconds: 600),
        // 3 days ago: 30 seconds (less than 1 min -> streak break)
        ReadingSession(bookId: 'b2', start: DateTime(2026, 11, 4, 18, 0), seconds: 30),
        // 4 days ago: 60 mins
        ReadingSession(bookId: 'b3', start: DateTime(2026, 11, 3, 14, 0), seconds: 3600),
      ];

      final legacy = ScopeStats.compute(sessions, now);
      final activity = ActivityStats.compute(sessions, now: now);

      expect(activity.todaySeconds, equals(legacy.today));
      expect(activity.weekSeconds, equals(legacy.week));
      expect(activity.totalSeconds, equals(legacy.total));
      expect(activity.streak, equals(legacy.streak));
      expect(activity.streak, equals(3)); // Nov 7, Nov 6, Nov 5 (Nov 4 had only 30s)
    });

    test('preserves streak when today has 0 activity but yesterday was active', () {
      final now = DateTime(2026, 11, 7, 10, 0);
      final sessions = [
        // Yesterday: 30 mins
        ReadingSession(bookId: 'b1', start: DateTime(2026, 11, 6, 21, 0), seconds: 1800),
        // Day before yesterday: 20 mins
        ReadingSession(bookId: 'b1', start: DateTime(2026, 11, 5, 21, 0), seconds: 1200),
      ];

      final legacy = ScopeStats.compute(sessions, now);
      final activity = ActivityStats.compute(sessions, now: now);

      expect(legacy.streak, equals(2));
      expect(activity.streak, equals(legacy.streak));
      expect(activity.todaySeconds, equals(0));
    });

    test('enforces 60-second threshold for active day counting', () {
      final now = DateTime(2026, 11, 7, 12, 0);
      final sessions = [
        ReadingSession(bookId: 'b1', start: DateTime(2026, 11, 7, 8, 0), seconds: 59),
        ReadingSession(bookId: 'b1', start: DateTime(2026, 11, 6, 8, 0), seconds: 60),
      ];

      final activity = ActivityStats.compute(sessions, now: now);
      expect(activity.activeDaysCount, equals(1));
      expect(activity.todaySeconds, equals(59));
      expect(activity.streak, equals(1)); // yesterday counted, today hasn't reached 60s yet
    });

    test('filters sessions correctly by scope', () {
      final now = DateTime(2026, 11, 7, 12, 0);
      final sessions = [
        ReadingSession(bookId: 'b1', start: now, seconds: 100, mode: 'scroll'),
        ReadingSession(bookId: 'a1', start: now, seconds: 200, mode: 'audiobook'),
        ReadingSession(bookId: 'p1', start: now, seconds: 300, mode: 'podcast'),
        ReadingSession(bookId: 'r1', start: now, seconds: 400, mode: 'radio'),
      ];

      final allStats = ActivityStats.compute(sessions, now: now, scope: 'all');
      final booksStats = ActivityStats.compute(sessions, now: now, scope: 'books');
      final audioStats = ActivityStats.compute(sessions, now: now, scope: 'audiobooks');
      final podStats = ActivityStats.compute(sessions, now: now, scope: 'podcasts');

      expect(allStats.todaySeconds, equals(1000));
      expect(booksStats.todaySeconds, equals(100));
      expect(audioStats.todaySeconds, equals(200));
      expect(podStats.todaySeconds, equals(700)); // podcast + radio
    });

    test('generates 84 daily contributions in 12 weeks Sunday-first', () {
      final now = DateTime(2026, 11, 7); // Saturday
      final sessions = [
        ReadingSession(bookId: 'b1', start: DateTime(2026, 11, 7), seconds: 1800), // 30 min (level 3)
        ReadingSession(bookId: 'b1', start: DateTime(2026, 11, 1), seconds: 4000), // Sunday (level 4)
      ];

      final activity = ActivityStats.compute(sessions, now: now);
      final grid = activity.compute12Weeks(now);

      expect(grid.length, equals(84));
      // First day of the grid must be Sunday (weekday == 7 in Dart)
      expect(grid.first.date.weekday, equals(DateTime.sunday));
      // Last day of the current week must be Saturday (weekday == 6 in Dart)
      expect(grid.last.date.weekday, equals(DateTime.saturday));
      // Level testing
      expect(grid.last.level, equals(3)); // Nov 7 (Saturday)
    });

    test('computes goal progress correctly', () {
      final now = DateTime(2026, 11, 7, 12, 0);
      final sessions = [
        ReadingSession(bookId: 'b1', start: now, seconds: 900), // 15 mins
      ];

      final activity = ActivityStats.compute(sessions, now: now, dailyGoalMinutes: 30);
      expect(activity.goalProgress, closeTo(0.5, 0.001));

      final activityFull = ActivityStats.compute([
        ReadingSession(bookId: 'b1', start: now, seconds: 3600), // 60 mins
      ], now: now, dailyGoalMinutes: 30);
      expect(activityFull.goalProgress, equals(1.0)); // clamped to 1.0
    });
  });
}
