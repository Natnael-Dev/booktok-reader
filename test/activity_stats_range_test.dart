import 'package:flutter_test/flutter_test.dart';

import 'package:booktok/models/annotations.dart';
import 'package:booktok/services/activity_stats.dart';

void main() {
  group('ActivityStats Range & Scope Equivalence Tests', () {
    test('Scope filtering separates books, audiobooks, podcasts and includes radio', () {
      final now = DateTime(2026, 3, 15, 12, 0);
      final sessions = [
        ReadingSession(bookId: 'b1', start: now, seconds: 1000, words: 500, mode: 'reading'),
        ReadingSession(bookId: 'a1', start: now, seconds: 1200, words: 0, mode: 'audiobook'),
        ReadingSession(bookId: 'p1', start: now, seconds: 1500, words: 0, mode: 'podcast'),
        ReadingSession(bookId: 'r1', start: now, seconds: 800, words: 0, mode: 'radio'),
      ];

      final allStats = ActivityStats.compute(sessions, now: now, scope: 'all');
      expect(allStats.totalSeconds, equals(4500));

      final booksStats = ActivityStats.compute(sessions, now: now, scope: 'books');
      expect(booksStats.totalSeconds, equals(1000));

      final audioStats = ActivityStats.compute(sessions, now: now, scope: 'audiobooks');
      expect(audioStats.totalSeconds, equals(1200));

      // D19: radio is counted in podcasts
      final podStats = ActivityStats.compute(sessions, now: now, scope: 'podcasts');
      expect(podStats.totalSeconds, equals(2300)); // 1500 + 800
    });

    test('Streak logic requires at least 60 seconds of daily activity', () {
      final now = DateTime(2026, 3, 15);
      final sessions = [
        // 50 seconds on the 15th (below 60s threshold)
        ReadingSession(bookId: 'b1', start: DateTime(2026, 3, 15, 10, 0), seconds: 50, words: 10, mode: 'reading'),
        // 120 seconds on the 14th
        ReadingSession(bookId: 'b1', start: DateTime(2026, 3, 14, 10, 0), seconds: 120, words: 30, mode: 'reading'),
        // 120 seconds on the 13th
        ReadingSession(bookId: 'b1', start: DateTime(2026, 3, 13, 10, 0), seconds: 120, words: 30, mode: 'reading'),
      ];

      // Since today (15th) is below 60s, streak from yesterday survives if today is ongoing
      final stats = ActivityStats.compute(sessions, now: now);
      expect(stats.streak, equals(2)); // 14th and 13th
    });
  });
}
