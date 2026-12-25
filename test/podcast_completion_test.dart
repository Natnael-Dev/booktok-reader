import 'dart:io';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/podcast.dart';
import 'package:booktok/screens/podcasts_view.dart';
import 'package:booktok/services/storage.dart';
import 'package:booktok/services/api_cache.dart';
import 'package:booktok/services/podcasts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    for (final channel in ['xyz.luan/audioplayers', 'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events', 'xyz.luan/audioplayers/events/booktok-audiobooks']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(MethodChannel(channel), (_) async => null);
    }
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Storage.data = Directory.systemTemp.createTempSync('podcast_completion');
    Storage.cache = Directory.systemTemp.createTempSync('podcast_completion_cache');
  });
  testWidgets('pull to refresh bypasses a fresh RSS disk cache', (tester) async {
    const url = 'https://example.com/refresh-feed';
    String rss(int count) => '<rss version="2.0"><channel><title>Refresh show</title>'
      '${List.generate(count, (i) => '<item><guid>episode-$i</guid><title>Episode $i</title><enclosure url="https://example.com/$i.mp3" type="audio/mpeg" /></item>').join()}'
      '</channel></rss>';
    var remoteCount = 1;
    MockClient client() => MockClient((_) async => http.Response(rss(remoteCount), 200));
    await tester.runAsync(() => http.runWithClient(
      () => ApiCache.get(url, ttl: const Duration(hours: 1)), client));
    var initial = true;
    await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.dark, Settings.i),
      home: PodcastScreen(feedUrl: url, loadFeed: () {
        if (initial) { initial = false; return Future.value(Podcasts.parseFeed(url, rss(1))); }
        return Podcasts.i.feed(url, refresh: true);
      })));
    await tester.pumpAndSettle();
    expect(find.text('1 episodes'), findsOneWidget);
    remoteCount = 2;
    // Start the refresh, let a frame subscribe the FutureBuilder to it, then let the
    // network finish, as a real device would (a future finished before its first build is never delivered in fake async).
    late Future<void> refresh;
    await tester.runAsync(() => http.runWithClient(
      () async { refresh = tester.widget<RefreshIndicator>(find.byType(RefreshIndicator)).onRefresh(); }, client));
    await tester.pump();
    await tester.runAsync(() => refresh);
    await tester.pumpAndSettle();
    expect(find.text('2 episodes'), findsOneWidget);
  });
  group('unreadable vs unreachable feed', () {
    tearDown(() => Podcasts.i.unreachable = false);
    testWidgets('null feed with a reachable host says the feed is not valid', (tester) async {
      Podcasts.i.unreachable = false;
      await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.dark, Settings.i),
        home: PodcastScreen(feedUrl: 'https://example.com/bad-feed', loadFeed: () => Future.value(null))));
      await tester.pumpAndSettle();
      expect(find.textContaining('may not be a valid podcast feed'), findsOneWidget);
      expect(find.textContaining('Check your connection'), findsNothing);
      expect(find.text('Retry'), findsOneWidget);
    });
    testWidgets('null feed while unreachable keeps the connection message', (tester) async {
      Podcasts.i.unreachable = true;
      await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.dark, Settings.i),
        home: PodcastScreen(feedUrl: 'https://example.com/offline-feed', loadFeed: () => Future.value(null))));
      await tester.pumpAndSettle();
      expect(find.textContaining('Check your connection'), findsOneWidget);
      expect(find.textContaining('may not be a valid podcast feed'), findsNothing);
      expect(find.text('Retry'), findsOneWidget);
    });
  });
  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('podcast detail count, search and actions fit phone at ${scale}x', (tester) async {
      tester.view..physicalSize = const Size(360, 1000)..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final pod = Podcast(feedUrl: 'https://example.com/feed', title: 'A thoughtful show with a very long name',
        author: 'A very long author name', episodes: [
          for (final title in ['Computing', 'Literature']) Episode(guid: title,
            feedUrl: 'https://example.com/feed', title: title, audioUrl: 'https://example.com/$title.mp3'),
        ]);
      await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.dark, Settings.i),
        home: MediaQuery(data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: PodcastScreen(feedUrl: pod.feedUrl, loadFeed: () async => pod))));
      await tester.pumpAndSettle();
      expect(find.text('2 episodes'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byType(TextField), 150, scrollable: find.byType(Scrollable).first);
      await tester.enterText(find.byType(TextField), 'Computing');
      await tester.pumpAndSettle();
      final result = find.descendant(of: find.byType(EpisodeRow), matching: find.text('Computing'));
      await tester.scrollUntilVisible(result, 150, scrollable: find.byType(Scrollable).first);
      expect(result, findsOneWidget);
      expect(find.text('Literature'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
