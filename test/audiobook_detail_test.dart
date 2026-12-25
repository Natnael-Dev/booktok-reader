import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/screens/audiobook_detail_widgets.dart';
import 'package:booktok/screens/audiobook_screen.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
  });

  group('Audiobook Detail Logic Tests', () {
    test('resolveTrackDownloadState returns none for local files without remote url', () {
      final track = AudioTrack(title: 'Ch 1', path: '/local/track.mp3', ms: 120000);
      expect(resolveTrackDownloadState(track, null), ChapterDownloadState.none);
    });

    test('resolveTrackDownloadState returns notDownloaded for remote track not yet cached', () {
      final track = AudioTrack(title: 'Ch 1', path: 'https://example.com/1.mp3', ms: 120000);
      expect(resolveTrackDownloadState(track, null), ChapterDownloadState.notDownloaded);
    });

    test('resolveTrackDownloadState returns downloading when progress is positive', () {
      final track = AudioTrack(title: 'Ch 1', path: 'https://example.com/1.mp3', ms: 120000);
      expect(resolveTrackDownloadState(track, 0.45), ChapterDownloadState.downloading);
    });

    test('resolveTrackDownloadState returns downloaded when local copy exists with source url', () {
      final track = AudioTrack(title: 'Ch 1', path: '/cached/1.mp3', url: 'https://example.com/1.mp3', ms: 120000);
      expect(resolveTrackDownloadState(track, null), ChapterDownloadState.downloaded);
    });
  });

  group('Audiobook Detail Widget Tests', () {
    testWidgets('TonalAudioCover renders headphones icon and title', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: const Scaffold(
            body: TonalAudioCover(title: 'The Great Gatsby', size: 140),
          ),
        ),
      );

      expect(find.text('The Great Gatsby'), findsOneWidget);
      expect(find.byIcon(LucideIcons.headphones), findsOneWidget);
    });

    testWidgets('ChapterListTile renders index, title, duration and download action', (tester) async {
      final track = AudioTrack(
        title: 'Chapter I: Down the Rabbit-Hole',
        path: 'https://archive.org/alice.mp3',
        ms: 754000,
      );

      bool downloadTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: Scaffold(
            body: ChapterListTile(
              track: track,
              index: 0,
              isCurrent: false,
              isPlaying: false,
              onTap: () {},
              onDownload: () => downloadTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Chapter I: Down the Rabbit-Hole'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.byIcon(LucideIcons.download), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.download));
      expect(downloadTapped, isTrue);
    });

    testWidgets('AudiobookScreen mounts cleanly with actions and facts', (tester) async {
      final book = Audiobook(
        id: 'test-detail-1',
        title: 'Pride and Prejudice',
        author: 'Jane Austen',
        narrator: 'Rosamund Pike',
        tracks: [
          AudioTrack(title: 'Chapter 1', path: '/local/1.mp3', ms: 120000),
          AudioTrack(title: 'Chapter 2', path: '/local/2.mp3', ms: 180000),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: AudiobookScreen(book: book),
        ),
      );

      expect(find.text('Pride and Prejudice'), findsWidgets);
      expect(find.text('Jane Austen'), findsWidgets);
      expect(find.textContaining('Read by Rosamund Pike'), findsOneWidget);
      expect(find.text('Play'), findsOneWidget);
    });
  });
}
