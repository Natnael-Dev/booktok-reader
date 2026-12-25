import 'dart:math' as math;

import '../models/annotations.dart';
import '../models/audiobook.dart';
import '../models/book.dart';
import '../models/podcast.dart';
import 'activity_stats.dart';

DateTime _normalizeDay(DateTime d) => DateTime(d.year, d.month, d.day);

class StatsSummary {
  const StatsSummary({
    required this.todaySeconds,
    required this.weekSeconds,
    required this.totalSeconds,
    required this.currentStreak,
    required this.bestStreak,
    required this.activeDays,
    required this.booksFinished,
    required this.audiobooksFinished,
    required this.episodesPlayed,
    required this.finishedThisYear,
    required this.totalSessions,
    required this.avgSessionSeconds,
    required this.wordsRead,
    required this.wpm,
    required this.highlightsCount,
    required this.libraryBooksCount,
    required this.audioOnShelfCount,
    required this.audioNotesCount,
    required this.audioFavoritesCount,
    required this.audioOfflineCount,
    required this.podcastShowsCount,
    required this.podcastInProgressCount,
    required this.podcastNotesCount,
    required this.podcastFavoritesCount,
    required this.podcastOfflineCount,
    required this.bookSeconds,
    required this.audioSeconds,
    required this.podcastSeconds,
    required this.hourlyDistribution,
    required this.modeDistribution,
  });

  final int todaySeconds;
  final int weekSeconds;
  final int totalSeconds;
  final int currentStreak;
  final int bestStreak;
  final int activeDays;
  final int booksFinished;
  final int audiobooksFinished;
  final int episodesPlayed;
  final int finishedThisYear;
  final int totalSessions;
  final int avgSessionSeconds;
  final int wordsRead;
  final int wpm;
  final int highlightsCount;
  final int libraryBooksCount;
  final int audioOnShelfCount;
  final int audioNotesCount;
  final int audioFavoritesCount;
  final int audioOfflineCount;
  final int podcastShowsCount;
  final int podcastInProgressCount;
  final int podcastNotesCount;
  final int podcastFavoritesCount;
  final int podcastOfflineCount;
  final int bookSeconds;
  final int audioSeconds;
  final int podcastSeconds;
  final List<int> hourlyDistribution;
  final Map<String, int> modeDistribution;

  static StatsSummary compute({
    required Iterable<ReadingSession> sessions,
    required Iterable<Book> books,
    required Iterable<Audiobook> audiobooks,
    required Iterable<Podcast> podcasts,
    required Map<String, EpisodeState> podcastStates,
    int highlightsCount = 0,
    String scope = 'all',
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final today = _normalizeDay(current);
    final inScopeSessions = sessions.where((s) => isSessionInScope(s, scope)).toList();

    final perDay = <DateTime, int>{};
    final hourly = List<int>.filled(24, 0);

    for (final s in inScopeSessions) {
      perDay.update(_normalizeDay(s.start), (v) => v + s.seconds, ifAbsent: () => s.seconds);
      hourly[s.start.hour] += s.seconds;
    }

    final totalSecs = inScopeSessions.fold(0, (a, x) => a + x.seconds);

    // Reading metrics
    final readingSessions = sessions.where((x) => !x.listening).toList();
    final readSecs = readingSessions.fold(0, (a, x) => a + x.seconds);
    final words = readingSessions.fold(0, (a, x) => a + x.words);
    final wpm = readSecs > 120 ? (words / (readSecs / 60)).round() : 0;

    final bookSecs = readSecs;
    final audioSecs = sessions.where((x) => x.mode == 'audiobook').fold(0, (a, x) => a + x.seconds);
    final podSecs = sessions.where((x) => x.mode == 'podcast' || x.mode == 'radio').fold(0, (a, x) => a + x.seconds);

    final todaySecs = perDay[today] ?? 0;
    var weekSecs = 0;
    for (var i = 0; i < 7; i++) {
      weekSecs += perDay[today.subtract(Duration(days: i))] ?? 0;
    }

    // Streak invariant to range filtering (calculated globally from perDay)
    var streak = 0;
    for (var d = (perDay[today] ?? 0) >= 60 ? today : today.subtract(const Duration(days: 1));
        (perDay[d] ?? 0) >= 60;
        d = d.subtract(const Duration(days: 1))) {
      streak++;
    }

    var best = 0, run = 0;
    final days = perDay.keys.toList()..sort();
    DateTime? prev;
    for (final d in days) {
      if ((perDay[d] ?? 0) < 60) continue;
      run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
      best = math.max(best, run);
      prev = d;
    }

    final finishedThisYear = books.where((b) => b.status == ReadStatus.finished && (b.finishedAt?.year ?? 0) == current.year).length;
    final booksFinished = books.where((b) => b.status == ReadStatus.finished).length;
    final audiobooksFinished = audiobooks.where((b) => b.finished).length;
    final episodesPlayed = podcastStates.values.where((x) => x.played).length;
    final avgSession = inScopeSessions.isEmpty ? 0 : totalSecs ~/ inScopeSessions.length;

    final audioNotes = audiobooks.fold(0, (a, b) => a + b.mark.notes.length);
    final podNotes = podcastStates.values.fold(0, (a, x) => a + x.mark.notes.length);
    final audioFav = audiobooks.where((b) => b.mark.favorite).length;
    final podFav = podcastStates.values.where((x) => x.mark.favorite).length;
    final audioOffline = audiobooks.where((b) => b.tracks.any((x) => !x.remote)).length;

    final podcastList = podcasts.toList();
    final inProgressPods = podcastList.where((p) => p.episodes.any((e) => (podcastStates[e.guid]?.posMs ?? 0) > 15000 && !(podcastStates[e.guid]?.played ?? false))).length;
    final downloadedPods = podcastList.fold(0, (a, p) => a + p.episodes.where((e) => (podcastStates[e.guid]?.localPath ?? '').isNotEmpty).length);

    final split = <String, int>{};
    if (scope == 'books') {
      for (final x in inScopeSessions) {
        split.update(x.mode, (v) => v + x.seconds, ifAbsent: () => x.seconds);
      }
    } else if (scope == 'all') {
      if (bookSecs > 0) split['Books'] = bookSecs;
      if (audioSecs > 0) split['Audiobooks'] = audioSecs;
      if (podSecs > 0) split['Podcasts'] = podSecs;
    }

    return StatsSummary(
      todaySeconds: todaySecs,
      weekSeconds: weekSecs,
      totalSeconds: totalSecs,
      currentStreak: streak,
      bestStreak: best,
      activeDays: perDay.values.where((s) => s >= 60).length,
      booksFinished: booksFinished,
      audiobooksFinished: audiobooksFinished,
      episodesPlayed: episodesPlayed,
      finishedThisYear: finishedThisYear,
      totalSessions: inScopeSessions.length,
      avgSessionSeconds: avgSession,
      wordsRead: words,
      wpm: wpm,
      highlightsCount: highlightsCount,
      libraryBooksCount: books.length,
      audioOnShelfCount: audiobooks.length,
      audioNotesCount: audioNotes,
      audioFavoritesCount: audioFav,
      audioOfflineCount: audioOffline,
      podcastShowsCount: podcastList.length,
      podcastInProgressCount: inProgressPods,
      podcastNotesCount: podNotes,
      podcastFavoritesCount: podFav,
      podcastOfflineCount: downloadedPods,
      bookSeconds: bookSecs,
      audioSeconds: audioSecs,
      podcastSeconds: podSecs,
      hourlyDistribution: hourly,
      modeDistribution: split,
    );
  }
}
