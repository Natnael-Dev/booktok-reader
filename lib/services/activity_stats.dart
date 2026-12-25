import '../models/annotations.dart';

DateTime _normalizeDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// Filter session by media scope: 'books', 'audiobooks', 'podcasts', or 'all'.
bool isSessionInScope(ReadingSession session, String scope) {
  return switch (scope) {
    'books' => !session.listening,
    'audiobooks' => session.mode == 'audiobook',
    'podcasts' => session.mode == 'podcast' || session.mode == 'radio',
    _ => true,
  };
}

/// Representation of a single day's activity level for heatmaps and charts.
class DailyContribution {
  const DailyContribution({
    required this.date,
    required this.seconds,
    required this.level,
  });

  final DateTime date;
  final int seconds;

  /// 0 = 0s, 1 = 1-14m, 2 = 15-29m, 3 = 30-59m, 4 = 60m+
  final int level;

  int get minutes => (seconds / 60).round();
}

/// Pure Dart service calculating streak, totals, daily goal, and contribution grids.
class ActivityStats {
  const ActivityStats({
    required this.todaySeconds,
    required this.weekSeconds,
    required this.totalSeconds,
    required this.streak,
    required this.bestStreak,
    required this.activeDaysCount,
    required this.perDay,
    required this.dailyGoalMinutes,
    required this.goalProgress,
  });

  final int todaySeconds;
  final int weekSeconds;
  final int totalSeconds;
  final int streak;
  final int bestStreak;
  final int activeDaysCount;
  final Map<DateTime, int> perDay;
  final int dailyGoalMinutes;
  final double goalProgress;

  int get todayMinutes => (todaySeconds / 60).round();
  int get weekMinutes => (weekSeconds / 60).round();
  int get totalMinutes => (totalSeconds / 60).round();

  /// Computes activity statistics from reading sessions.
  factory ActivityStats.compute(
    Iterable<ReadingSession> rawSessions, {
    DateTime? now,
    int dailyGoalMinutes = 30,
    String scope = 'all',
  }) {
    final current = now ?? DateTime.now();
    final today = _normalizeDay(current);
    final sessions = rawSessions.where((s) => isSessionInScope(s, scope)).toList();

    final perDay = <DateTime, int>{};
    var totalSeconds = 0;

    for (final s in sessions) {
      final dayKey = _normalizeDay(s.start);
      perDay.update(dayKey, (v) => v + s.seconds, ifAbsent: () => s.seconds);
      totalSeconds += s.seconds;
    }

    final todaySeconds = perDay[today] ?? 0;

    // Rolling 7 days including today
    var weekSeconds = 0;
    for (var i = 0; i < 7; i++) {
      final d = DateTime(today.year, today.month, today.day - i);
      weekSeconds += perDay[d] ?? 0;
    }

    // Active days count (days with >= 60 seconds)
    final activeDays = perDay.entries.where((e) => e.value >= 60).map((e) => e.key).toSet();
    final activeDaysCount = activeDays.length;

    // Current streak (active if today >= 60s, or survives if today is ongoing and yesterday was active)
    var streak = 0;
    var d = todaySeconds >= 60 ? today : DateTime(today.year, today.month, today.day - 1);
    while ((perDay[d] ?? 0) >= 60) {
      streak++;
      d = DateTime(d.year, d.month, d.day - 1);
    }

    // Best streak ever
    var bestStreak = 0;
    var currentRun = 0;
    final sortedDays = perDay.keys.toList()..sort();
    DateTime? prevDay;

    for (final day in sortedDays) {
      if ((perDay[day] ?? 0) < 60) continue;
      if (prevDay == null) {
        currentRun = 1;
      } else {
        final diff = day.difference(prevDay).inDays;
        if (diff == 1) {
          currentRun++;
        } else if (diff > 1) {
          currentRun = 1;
        }
      }
      prevDay = day;
      if (currentRun > bestStreak) {
        bestStreak = currentRun;
      }
    }
    if (streak > bestStreak) {
      bestStreak = streak;
    }

    // Goal progress (clamped to 0.0 .. 1.0)
    final goalSeconds = (dailyGoalMinutes <= 0 ? 30 : dailyGoalMinutes) * 60;
    final goalProgress = (todaySeconds / goalSeconds).clamp(0.0, 1.0);

    return ActivityStats(
      todaySeconds: todaySeconds,
      weekSeconds: weekSeconds,
      totalSeconds: totalSeconds,
      streak: streak,
      bestStreak: bestStreak,
      activeDaysCount: activeDaysCount,
      perDay: perDay,
      dailyGoalMinutes: dailyGoalMinutes,
      goalProgress: goalProgress,
    );
  }

  /// Calculates intensity level 0..4 for a given number of seconds.
  static int levelForSeconds(int seconds) {
    if (seconds <= 0) return 0;
    final minutes = seconds / 60;
    if (minutes < 15) return 1;
    if (minutes < 30) return 2;
    if (minutes < 60) return 3;
    return 4;
  }

  /// Produces 12 weeks of daily contributions ending at the end of the current week (Sunday-first).
  /// Exactly 84 days (12 weeks × 7 days).
  List<DailyContribution> compute12Weeks(DateTime current) {
    final today = _normalizeDay(current);
    // Sunday is weekday 7 in Dart DateTime (1 = Monday, 7 = Sunday)
    // For a Sunday-first column: Sunday is offset 0, Monday offset 1 ... Saturday offset 6.
    final dayOfWeekSunday0 = today.weekday % 7; // Sunday=0, Monday=1, ... Saturday=6
    final startOfCurrentWeek = DateTime(today.year, today.month, today.day - dayOfWeekSunday0);
    // 12 weeks total: 11 full weeks before the current week, plus current week (7 days)
    final gridStartDate = DateTime(startOfCurrentWeek.year, startOfCurrentWeek.month, startOfCurrentWeek.day - (11 * 7));

    final contributions = <DailyContribution>[];
    for (var i = 0; i < 84; i++) {
      final date = DateTime(gridStartDate.year, gridStartDate.month, gridStartDate.day + i);
      final secs = perDay[date] ?? 0;
      contributions.add(DailyContribution(
        date: date,
        seconds: secs,
        level: levelForSeconds(secs),
      ));
    }
    return contributions;
  }
}
