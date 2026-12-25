import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/core/ui.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/screens/audiobook_detail_widgets.dart';
import 'package:booktok/screens/audiobook_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  group('Audiobook Detail Widgets', () {
    test('resolveTrackDownloadState computes download states correctly', () {
      final local = AudioTrack(title: 'T1', path: '/local/path.mp3');
      expect(resolveTrackDownloadState(local, null), ChapterDownloadState.none);

      final remote = AudioTrack(title: 'T2', path: 'https://archive.org/t2.mp3');
      expect(resolveTrackDownloadState(remote, null), ChapterDownloadState.notDownloaded);

      expect(resolveTrackDownloadState(remote, 0.45), ChapterDownloadState.downloading);

      final downloaded = AudioTrack(title: 'T3', path: '/local/cached.mp3', url: 'https://archive.org/t3.mp3');
      expect(resolveTrackDownloadState(downloaded, null), ChapterDownloadState.downloaded);
    });

    testWidgets('TonalAudioCover renders title and headphones icon', (tester) async {
      await tester.pumpWidget(
        wrap(
          const TonalAudioCover(title: 'The Odyssey', size: 140),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('The Odyssey'), findsOneWidget);
    });

    testWidgets('ChapterListTile renders active chapter styling and duration', (tester) async {
      final track = AudioTrack(title: 'Chapter One', path: '/track1.mp3', ms: 154000);
      var tapped = false;

      await tester.pumpWidget(
        wrap(
          ChapterListTile(
            track: track,
            index: 0,
            isCurrent: true,
            isPlaying: false,
            onTap: () => tapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chapter One'), findsOneWidget);
      expect(find.text(fmtDuration(track.ms ~/ 1000)), findsOneWidget);

      await tester.tap(find.text('Chapter One'));
      expect(tapped, isTrue);
    });

    testWidgets('AudiobookScreen renders book title, author and chapter tiles', (tester) async {
      final book = Audiobook(
        id: 'book-details-test',
        title: 'Dracula',
        author: 'Bram Stoker',
        tracks: [
          AudioTrack(title: 'Jonathan Harker Journal', path: '/drac1.mp3', ms: 240000),
          AudioTrack(title: 'Chapter 2', path: '/drac2.mp3', ms: 300000),
        ],
        trackIndex: 0,
        positionMs: 50000,
      );

      await tester.pumpWidget(
        wrap(
          AudiobookScreen(book: book),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dracula'), findsWidgets);
      expect(find.text('Bram Stoker'), findsWidgets);
      expect(find.text('Jonathan Harker Journal'), findsOneWidget);
      expect(find.text('Chapter 2'), findsOneWidget);
    });
  });
}
