import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/podcast.dart';
import 'package:booktok/core/ui.dart';
import 'package:booktok/screens/podcasts_view.dart';
import 'package:booktok/screens/podcasts_widgets.dart';
import 'package:booktok/services/storage.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      theme: buildTheme(Brightness.dark, Settings.i),
      home: Scaffold(body: child),
    );
  }

  group('Podcasts Tab Widgets & Sheets Tests', () {
    testWidgets('FollowingShowsRail renders shows horizontally with 80dp covers', (tester) async {
      final shows = [
        Podcast(title: 'Huberman Lab', author: 'Andrew Huberman', feedUrl: 'https://huberman.com/feed.xml'),
        Podcast(title: 'Hardcore History', author: 'Dan Carlin', feedUrl: 'https://dancarlin.com/feed.xml'),
      ];
      Podcast? opened;
      Podcast? longPressed;

      await tester.pumpWidget(
        wrap(
          FollowingShowsRail(
            shows: shows,
            onOpenShow: (s) => opened = s,
            onLongPressShow: (s) => longPressed = s,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Following'), findsOneWidget);
      expect(find.text('Huberman Lab'), findsOneWidget);
      expect(find.text('Hardcore History'), findsOneWidget);

      await tester.tap(find.text('Huberman Lab'));
      expect(opened?.title, equals('Huberman Lab'));

      await tester.longPress(find.text('Hardcore History'));
      expect(longPressed?.title, equals('Hardcore History'));
    });

    testWidgets('NewEpisodesSection renders compact rows and handles play action', (tester) async {
      final episodes = [
        Episode(
          guid: 'ep-1',
          feedUrl: 'https://show.com/feed',
          title: 'The AI Shift',
          podcastTitle: 'Tech Forward',
          audioUrl: 'https://show.com/ep1.mp3',
          durationMs: 32 * 60 * 1000,
        ),
      ];
      Episode? played;
      Episode? opened;

      await tester.pumpWidget(
        wrap(
          NewEpisodesSection(
            episodes: episodes,
            onPlay: (ep) => played = ep,
            onOpenEpisode: (ep) => opened = ep,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('New episodes'), findsOneWidget);
      expect(find.text('The AI Shift'), findsOneWidget);
      expect(find.text('Tech Forward'), findsOneWidget);
      expect(find.text('32 min'), findsOneWidget);

      // Tap play circle
      await tester.tap(find.byIcon(LucideIcons.play));
      expect(played?.guid, equals('ep-1'));

      // Tap card body
      await tester.tap(find.text('The AI Shift'));
      expect(opened?.guid, equals('ep-1'));
    });

    testWidgets('FypFeedCard displays 96dp layout, genre pill, and toggles follow optimistically', (tester) async {
      final hit = PodcastHit(
        id: '123',
        title: 'Darknet Diaries',
        author: 'Jack Rhysider',
        genre: 'True Crime',
        feedUrl: 'https://darknetdiaries.com/feed.xml',
      );
      bool followToggled = false;
      bool playedLatest = false;
      bool tapped = false;

      await tester.pumpWidget(
        wrap(
          FypFeedCard(
            hit: hit,
            isFollowing: false,
            onToggleFollow: () => followToggled = true,
            onPlayLatest: () => playedLatest = true,
            onTap: () => tapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Darknet Diaries'), findsOneWidget);
      expect(find.text('Jack Rhysider'), findsOneWidget);
      expect(find.text('True Crime'), findsOneWidget);
      expect(find.text('Follow'), findsOneWidget);

      // Toggle follow
      await tester.tap(find.text('Follow'));
      await tester.pump();

      expect(followToggled, isTrue);
      expect(find.text('Following'), findsOneWidget);
      expect(find.byIcon(LucideIcons.check), findsOneWidget);

      // Play latest episode
      await tester.tap(find.byIcon(LucideIcons.play));
      expect(playedLatest, isTrue);

      // Tap card
      await tester.tap(find.text('Darknet Diaries'));
      expect(tapped, isTrue);
    });

    testWidgets('TuneFeedSheet displays genre chips, toggles and applies selection via Done', (tester) async {
      List<String>? applied;

      await tester.pumpWidget(
        wrap(
          TuneFeedSheet(
            selectedTopics: const ['Technology'],
            onApply: (topics) => applied = topics,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tune your feed'), findsOneWidget);
      expect(find.text('Pick what you want to hear more of.'), findsOneWidget);
      expect(find.text('Technology'), findsOneWidget);
      expect(find.text('Science'), findsOneWidget);

      // Tap to toggle Science
      await tester.tap(find.text('Science'));
      await tester.pump();

      // Tap Done
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(applied, contains('Technology'));
      expect(applied, contains('Science'));
    });
  });

  group('Podcasts tab states', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Settings.i.load();
      final root = Directory.systemTemp.createTempSync('t111_storage_test');
      Storage.cache = Directory('${root.path}/cache')..createSync();
      Storage.data = Directory('${root.path}/data')..createSync();
      Storage.images = Directory('${root.path}/images')..createSync();
    });

    Widget scaled(Widget child, {double textScale = 1.0}) {
      return MaterialApp(
        theme: buildTheme(Brightness.dark, Settings.i),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(body: child),
      );
    }

    testWidgets('shows the follow hint in place of the rail when nothing is followed', (tester) async {
      await tester.pumpWidget(scaled(const PodcastsScreen()));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Follow shows to see them here'), findsOneWidget);
      expect(find.text('Following'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('For you shows an EmptyState with search guidance when offline', (tester) async {
      await tester.pumpWidget(scaled(const PodcastsScreen()));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('Search above for a show, or add one by RSS link.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('search with no results shows an EmptyState', (tester) async {
      await tester.pumpWidget(scaled(const PodcastsScreen()));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.enterText(find.byType(TextField).first, 'zzqxnoresult');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('No shows found'), findsOneWidget);
      expect(find.byType(EmptyState), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    });

    testWidgets('Follow pill does not overflow at text scale 1.3', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final hit = PodcastHit(
        id: '9',
        title: 'A very long podcast title that wraps over two lines on a phone',
        author: 'An author with a rather long name indeed',
        genre: 'Society and culture',
        feedUrl: 'https://example.com/feed.xml',
      );

      await tester.pumpWidget(
        scaled(
          FypFeedCard(
            hit: hit,
            isFollowing: false,
            onToggleFollow: () {},
            onPlayLatest: () {},
            onTap: () {},
          ),
          textScale: 1.3,
        ),
      );
      await tester.pump();

      expect(find.text('Follow'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        scaled(
          FypFeedCard(
            hit: hit,
            isFollowing: true,
            onToggleFollow: () {},
            onPlayLatest: () {},
            onTap: () {},
          ),
          textScale: 1.3,
        ),
      );
      await tester.pump();

      expect(find.text('Following'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
