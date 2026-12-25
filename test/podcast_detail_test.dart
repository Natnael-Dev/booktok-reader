import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/podcast.dart';
import 'package:booktok/screens/podcasts_view.dart';
import 'package:booktok/services/podcasts.dart';
import 'package:booktok/services/storage.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Storage.data = Directory.systemTemp.createTempSync('pod_test');
    await Settings.i.load();
    await Podcasts.i.load();
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      theme: buildTheme(Brightness.dark, Settings.i),
      home: Scaffold(body: child),
    );
  }

  group('Podcast Detail & Episode Tests', () {
    test('Episode stage mapping accurately identifies started (in progress) episodes', () {
      final e1 = Episode(
        guid: 'ep-1',
        feedUrl: 'https://example.com/feed.xml',
        title: 'Episode 1',
        audioUrl: 'https://example.com/ep1.mp3',
        published: DateTime(2026, 1, 1),
      );
      final e2 = Episode(
        guid: 'ep-2',
        feedUrl: 'https://example.com/feed.xml',
        title: 'Episode 2',
        audioUrl: 'https://example.com/ep2.mp3',
        published: DateTime(2026, 1, 2),
      );
      final e3 = Episode(
        guid: 'ep-3',
        feedUrl: 'https://example.com/feed.xml',
        title: 'Episode 3',
        audioUrl: 'https://example.com/ep3.mp3',
        published: DateTime(2026, 1, 3),
      );

      // Default: unplayed
      expect(Podcasts.i.stage(e1), equals('unplayed'));

      // Partially played (> 15000 ms): started
      Podcasts.i.states[e2.guid] = EpisodeState(episode: e2, posMs: 30000, played: false);
      expect(Podcasts.i.stage(e2), equals('started'));

      // Finished: played
      Podcasts.i.states[e3.guid] = EpisodeState(episode: e3, posMs: 60000, played: true);
      expect(Podcasts.i.stage(e3), equals('played'));
    });

    testWidgets('EpisodeRow renders title, metadata, and handles play toggle', (tester) async {
      final ep = Episode(
        guid: 'ep-test-1',
        feedUrl: 'https://example.com/feed.xml',
        title: 'Cybersecurity In Depth',
        audioUrl: 'https://example.com/audio.mp3',
        published: DateTime.now(),
        durationMs: 1800000, // 30 mins
      );
      bool playTapped = false;
      bool downloadTapped = false;

      await tester.pumpWidget(
        wrap(
          EpisodeRow(
            episode: ep,
            onPlayToggle: () => playTapped = true,
            onDownloadTap: () => downloadTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cybersecurity In Depth'), findsOneWidget);
      expect(find.textContaining('30m'), findsOneWidget);
      expect(find.byIcon(LucideIcons.play), findsOneWidget);
      expect(find.byIcon(LucideIcons.arrowDownToLine), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.play));
      expect(playTapped, isTrue);

      await tester.tap(find.byIcon(LucideIcons.arrowDownToLine));
      expect(downloadTapped, isTrue);
    });

    testWidgets('EpisodeRow handles played state with opacity and checkmark', (tester) async {
      final ep = Episode(
        guid: 'ep-played',
        feedUrl: 'https://example.com/feed.xml',
        title: 'Completed Episode',
        audioUrl: 'https://example.com/audio.mp3',
        published: DateTime.now(),
      );
      Podcasts.i.setPlayed(ep, true);

      await tester.pumpWidget(
        wrap(
          EpisodeRow(episode: ep),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Completed Episode'), findsOneWidget);
      expect(find.byIcon(LucideIcons.check), findsOneWidget);

      final opacityFinder = find.byType(Opacity);
      expect(opacityFinder, findsWidgets);
      final opacityWidget = tester.widget<Opacity>(opacityFinder.first);
      expect(opacityWidget.opacity, equals(0.55));
    });

    testWidgets('EpisodeRow works without podcast parameter (backward compatibility)', (tester) async {
      final ep = Episode(
        guid: 'ep-compat',
        feedUrl: 'https://example.com/feed.xml',
        title: 'Standalone Episode',
        audioUrl: 'https://example.com/audio.mp3',
        podcastTitle: 'Show Title',
        published: DateTime.now(),
      );

      await tester.pumpWidget(
        wrap(
          EpisodeRow(episode: ep, showShow: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Standalone Episode'), findsOneWidget);
      expect(find.text('Show Title'), findsWidgets);
    });

    testWidgets('showPodcastMoreSheet displays options and mark all played', (tester) async {
      final ep1 = Episode(
        guid: 'sh-ep1',
        feedUrl: 'https://example.com/feed.xml',
        title: 'Episode One',
        audioUrl: 'https://example.com/ep1.mp3',
      );
      final pod = Podcast(
        title: 'Daily Tech',
        author: 'Tech Media',
        feedUrl: 'https://example.com/feed.xml',
        episodes: [ep1],
      );

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showPodcastMoreSheet(ctx, pod),
              child: const Text('Open Menu'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Menu'));
      await tester.pumpAndSettle();

      expect(find.text('Daily Tech'), findsWidgets);
      expect(find.text('Follow show'), findsOneWidget);
      expect(find.text('Mark all as played'), findsOneWidget);

      await tester.tap(find.text('Mark all as played'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      expect(Podcasts.i.played(ep1), isTrue);
    });
  });
}
