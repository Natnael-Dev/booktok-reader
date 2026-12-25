import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:booktok/core/settings.dart';
import 'package:booktok/models/podcast.dart';
import 'package:booktok/services/fyp.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
  });

  group('FypService Recommendation Engine Tests', () {
    test('canonicalGenres map contains key categories and IDs', () {
      expect(canonicalGenres['Technology'], equals(1318));
      expect(canonicalGenres['Science'], equals(1533));
      expect(canonicalGenres['News'], equals(1489));
      expect(canonicalGenres['History'], equals(1487));
      expect(canonicalGenres['Business'], equals(1321));
    });

    test('normalizeGenre standardizes casing, ampersands and punctuation', () {
      expect(normalizeGenre('Society & Culture'), equals('societyandculture'));
      expect(normalizeGenre('Health & Fitness'), equals('healthandfitness'));
      expect(normalizeGenre('True Crime'), equals('truecrime'));
      expect(normalizeGenre('Technology'), equals('technology'));
    });

    test('Settings fypTopics round-trips correctly', () {
      expect(Settings.i.fypTopics, isEmpty);
      Settings.i.fypTopics = ['Technology', 'Science'];
      expect(Settings.i.fypTopics, equals(['Technology', 'Science']));
    });

    test('rankCandidates excludes shows that the user already subscribes to', () {
      final candidates = [
        PodcastHit(id: '1', title: 'Tech News Today', genre: 'Technology', feedUrl: 'https://tnt.com/feed.xml'),
        PodcastHit(id: '2', title: 'Science Hour', genre: 'Science', feedUrl: 'https://science.com/feed.xml'),
        PodcastHit(id: '3', title: 'History Deep Dive', genre: 'History', feedUrl: 'https://history.com/feed.xml'),
      ];

      final subscriptions = [
        Podcast(title: 'Science Hour', author: 'Host', feedUrl: 'https://science.com/feed.xml'),
      ];

      final ranked = FypService.i.rankCandidates(
        candidates: candidates,
        userTopics: ['Technology'],
        subscriptions: subscriptions,
        daySeed: 20261109,
      );

      final titles = ranked.map((h) => h.title).toList();
      expect(titles, contains('Tech News Today'));
      expect(titles, contains('History Deep Dive'));
      expect(titles, isNot(contains('Science Hour')));
    });

    test('rankCandidates gives topic match +40 points boost', () {
      final candidates = [
        PodcastHit(id: '10', title: 'Generic Show', genre: 'Comedy', feedUrl: 'https://comedy.com/feed.xml'),
        PodcastHit(id: '11', title: 'Tech Radar', genre: 'Technology', feedUrl: 'https://radar.com/feed.xml'),
      ];

      final ranked = FypService.i.rankCandidates(
        candidates: candidates,
        userTopics: ['Technology'],
        subscriptions: [],
        daySeed: 100,
      );

      // Tech Radar gets topic boost (+40) and easily ranks first despite being 2nd in candidate order
      expect(ranked.first.title, equals('Tech Radar'));
    });

    test('rankCandidates gives followed genre affinity boost', () {
      final candidates = [
        PodcastHit(id: '20', title: 'Show A', genre: 'Comedy', feedUrl: 'https://a.com/feed.xml'),
        PodcastHit(id: '21', title: 'Show B', genre: 'History', feedUrl: 'https://b.com/feed.xml'),
      ];

      // User has 2 subscriptions in History
      final subscriptions = [
        Podcast(title: 'Rome', author: 'Author', feedUrl: 'https://rome.com/feed.xml', categories: ['History']),
        Podcast(title: 'Greece', author: 'Author', feedUrl: 'https://greece.com/feed.xml', categories: ['History']),
      ];

      final ranked = FypService.i.rankCandidates(
        candidates: candidates,
        userTopics: [],
        subscriptions: subscriptions,
        daySeed: 50,
      );

      // Show B gets affinity boost (2 * 20 = +40) and ranks above Show A
      expect(ranked.first.title, equals('Show B'));
    });

    test('rankCandidates is 100% deterministic with identical daySeed', () {
      final candidates = List.generate(
        15,
        (i) => PodcastHit(
          id: '$i',
          title: 'Candidate $i',
          genre: i.isEven ? 'Technology' : 'Science',
          feedUrl: 'https://feed$i.com/rss',
        ),
      );

      final run1 = FypService.i.rankCandidates(
        candidates: candidates,
        userTopics: ['Technology'],
        subscriptions: [],
        daySeed: 20261109,
      );

      final run2 = FypService.i.rankCandidates(
        candidates: candidates,
        userTopics: ['Technology'],
        subscriptions: [],
        daySeed: 20261109,
      );

      expect(run1.map((h) => h.id).toList(), equals(run2.map((h) => h.id).toList()));
    });
  });
}
