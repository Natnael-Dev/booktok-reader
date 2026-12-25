import 'dart:math' as math;

import '../core/settings.dart';
import '../models/podcast.dart';
import 'podcasts.dart';

/// Normalized canonical podcast genre names and their Apple directory genre IDs.
const Map<String, int> canonicalGenres = {
  'Technology': 1318,
  'News': 1489,
  'History': 1487,
  'Science': 1533,
  'Comedy': 1303,
  'True Crime': 1488,
  'Business': 1321,
  'Society & Culture': 1324,
  'Health': 1512,
  'Education': 1304,
  'Arts': 1301,
  'Religion & Spirituality': 1314,
  'Music': 1310,
  'Fiction': 1483,
  'Sports': 1545,
  'Kids & Family': 1305,
  'TV & Film': 1309,
};

/// Normalizes a genre string for robust, case/punctuation-insensitive matching.
String normalizeGenre(String raw) {
  return raw
      .toLowerCase()
      .replaceAll('&', 'and')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');
}

/// Pure ranking and recommendation engine for podcasts on BookTok.
///
/// Fully on-device, zero external tracking, deterministic ranking with daily variation.
class FypService {
  FypService._();
  static final FypService i = FypService._();

  List<PodcastHit>? _cachedFeed;
  DateTime? _cachedAt;
  static const Duration _cacheTtl = Duration(hours: 6);

  /// Computes a daily seed based on the current UTC date.
  int get currentDaySeed {
    final now = DateTime.now().toUtc();
    return now.year * 1000 + now.month * 50 + now.day;
  }

  /// Pure ranking function that scores and orders candidate hits.
  ///
  /// Criteria:
  /// - Excludes shows the user is already subscribed to.
  /// - Topic Match: +40 pts if candidate matches chosen user topics.
  /// - Followed Genre Affinity: +20 pts per existing subscription in this genre (capped at 3).
  /// - Base Rank: preserves popularity order from the directory (+100 - index).
  /// - Day Jitter: deterministic hash with daySeed (0..14 pts) for fresh daily variety.
  List<PodcastHit> rankCandidates({
    required List<PodcastHit> candidates,
    required List<String> userTopics,
    required List<Podcast> subscriptions,
    required int daySeed,
  }) {
    final subFeedUrls = <String>{};
    final subTitles = <String>{};
    final genreCounts = <String, int>{};

    for (final sub in subscriptions) {
      if (sub.feedUrl.isNotEmpty) subFeedUrls.add(sub.feedUrl.toLowerCase().trim());
      if (sub.title.isNotEmpty) subTitles.add(sub.title.toLowerCase().trim());
      for (final cat in sub.categories) {
        final norm = normalizeGenre(cat);
        genreCounts[norm] = (genreCounts[norm] ?? 0) + 1;
      }
    }

    final normalizedUserTopics = userTopics.map(normalizeGenre).toSet();

    final scored = <(PodcastHit, int)>[];

    for (var idx = 0; idx < candidates.length; idx++) {
      final hit = candidates[idx];

      // Exclusion gate: check feedUrl and title
      final hitFeed = hit.feedUrl?.toLowerCase().trim();
      final hitTitle = hit.title.toLowerCase().trim();
      if ((hitFeed != null && subFeedUrls.contains(hitFeed)) || subTitles.contains(hitTitle)) {
        continue;
      }

      final normHitGenre = normalizeGenre(hit.genre);
      var score = math.max(0, 100 - idx);

      // Topic Match boost
      if (normalizedUserTopics.contains(normHitGenre)) {
        score += 40;
      }

      // Affinity boost from followed shows
      final affinity = genreCounts[normHitGenre] ?? 0;
      score += 20 * math.min(affinity, 3);

      // Deterministic day-seeded jitter
      final hash = (hit.id.hashCode ^ daySeed).abs();
      score += hash % 15;

      scored.add((hit, score));
    }

    // Sort descending by score
    scored.sort((a, b) => b.$2.compareTo(a.$2));

    // Deduplicate by id or title
    final seenIds = <String>{};
    final seenTitles = <String>{};
    final result = <PodcastHit>[];

    for (final entry in scored) {
      final h = entry.$1;
      if (h.id.isNotEmpty && !seenIds.add(h.id)) continue;
      if (h.title.isNotEmpty && !seenTitles.add(h.title.toLowerCase().trim())) continue;
      result.add(h);
      if (result.length >= 30) break;
    }

    return result;
  }

  /// Fetches candidates and returns a ranked recommendation list.
  ///
  /// Uses cached feed if fresh, unless [forceRefresh] is true.
  Future<List<PodcastHit>> getRecommendations({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _cachedFeed != null &&
        _cachedAt != null &&
        now.difference(_cachedAt!) < _cacheTtl) {
      return _cachedFeed!;
    }

    final userTopics = Settings.i.fypTopics;
    final subscriptions = Podcasts.i.subscriptions;

    final pool = <PodcastHit>[];

    // Always fetch top charts for high-quality baseline pool
    try {
      final topHits = await Podcasts.i.top();
      pool.addAll(topHits);
    } catch (_) {
      // Offline or network error handled by caller / cache fallback
    }

    // Fetch genre-specific hits for selected topics
    if (userTopics.isNotEmpty) {
      for (final topic in userTopics.take(3)) {
        final genreId = canonicalGenres[topic];
        try {
          final hits = await Podcasts.i.search(topic, genre: genreId);
          pool.addAll(hits);
        } catch (_) {}
      }
    }

    if (pool.isEmpty && _cachedFeed != null) {
      return _cachedFeed!;
    }

    final ranked = rankCandidates(
      candidates: pool,
      userTopics: userTopics,
      subscriptions: subscriptions,
      daySeed: currentDaySeed,
    );

    _cachedFeed = ranked;
    _cachedAt = now;
    return ranked;
  }
}
