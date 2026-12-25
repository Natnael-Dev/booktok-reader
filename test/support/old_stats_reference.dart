import 'dart:math' as math;
import 'package:booktok/models/annotations.dart';
import 'package:booktok/services/stat_widgets.dart';

/// The stats calculations as they were before they moved into one service.
/// Kept so tests can check that the current code gives the same numbers.
class OldStatsReference {
  static DateTime normalizeDay(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Verbatim streak calculation
  static int computeStreak(Map<DateTime, int> perDay, DateTime today) {
    var streak = 0;
    for (var d = perDay.containsKey(today) ? today : today.subtract(const Duration(days: 1));
        (perDay[d] ?? 0) >= 60;
        d = d.subtract(const Duration(days: 1))) {
      streak++;
    }
    return streak;
  }

  /// Verbatim best streak calculation
  static int computeBestStreak(Map<DateTime, int> perDay) {
    var best = 0, run = 0;
    final days = perDay.keys.toList()..sort();
    DateTime? prev;
    for (final d in days) {
      if ((perDay[d] ?? 0) < 60) continue;
      run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
      best = math.max(best, run);
      prev = d;
    }
    return best;
  }

  /// Verbatim week seconds
  static int computeWeekSeconds(Map<DateTime, int> perDay, DateTime today) {
    return [for (var i = 0; i < 7; i++) perDay[today.subtract(Duration(days: i))] ?? 0]
        .fold(0, (a, b) => a + b);
  }

  /// Verbatim hourly distribution
  static List<int> computePerHour(List<ReadingSession> sessions) {
    final perHour = List<int>.filled(24, 0);
    for (final x in sessions) {
      perHour[x.start.hour] += x.seconds;
    }
    return perHour;
  }

  /// Verbatim ScopeStats.compute
  static ScopeStats computeScopeStats(Iterable<ReadingSession> sessions, DateTime now) {
    DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
    final perDay = <DateTime, int>{};
    var total = 0;
    for (final s in sessions) {
      perDay.update(day(s.start), (v) => v + s.seconds, ifAbsent: () => s.seconds);
      total += s.seconds;
    }
    final today = day(now);
    var week = 0;
    for (var i = 0; i < 7; i++) {
      week += perDay[DateTime(today.year, today.month, today.day - i)] ?? 0;
    }
    var streak = 0;
    var d = (perDay[today] ?? 0) >= 60 ? today : DateTime(today.year, today.month, today.day - 1);
    while ((perDay[d] ?? 0) >= 60) {
      streak++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return ScopeStats(today: perDay[today] ?? 0, week: week, total: total, streak: streak);
  }
}
