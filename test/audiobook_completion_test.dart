import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/screens/audiobook_screen.dart';
import 'package:booktok/screens/audiobooks_screen.dart';
import 'package:booktok/services/free_audio.dart';
import 'package:booktok/screens/player_screen.dart';
import 'package:booktok/services/audio.dart';
import 'package:booktok/services/downloads.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:booktok/services/storage.dart';
import 'dart:io';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Storage.data = Directory.systemTemp.createTempSync('audio_completion');
    Storage.cache = Directory.systemTemp.createTempSync('audio_completion_cache');
    Downloads.i.progress.clear();
  });
  testWidgets('local detail exposes working chapter downloads and chapter resume', (tester) async {
    tester.view..physicalSize = const Size(360, 900)..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final book = Audiobook(id: 'completion', title: 'A very long audiobook title', author: 'Author',
      trackIndex: 1, positionMs: 1000, tracks: [
        AudioTrack(title: 'First chapter', path: 'https://example.com/1.mp3', ms: 60000),
        AudioTrack(title: 'Second chapter', path: 'https://example.com/2.mp3', ms: 60000),
      ]);
    Downloads.i.progress[AudioLibrary.trackKey(book, 1)] = .4;
    await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.dark, Settings.i),
      home: MediaQuery(data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: AudiobookScreen(book: book))));
    await tester.pump();
    expect(find.text('Resume · Chapter 2'), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(ChapterDownload).last, 180);
    expect(find.byTooltip('Download chapter'), findsOneWidget);
    expect(find.byTooltip('Cancel download'), findsOneWidget);
    final button = tester.widget<IconButton>(find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Download chapter'));
    expect(button.onPressed, isNotNull);
    await tester.tap(find.byTooltip('Cancel download'));
    expect(Downloads.i.cancelled(AudioLibrary.trackKey(book, 1)), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('free detail follows the current chapter when playback state changes', (tester) async {
    tester.view..physicalSize = const Size(360, 1200)..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tracks = [for (final title in ['First chapter', 'Second chapter'])
      AudioTrack(title: title, path: '/local/$title.mp3', ms: 60000)];
    final book = Audiobook(id: 'free-current', title: 'Free book', tracks: tracks,
      source: 'librivox', sourceKey: 'free-fixture', trackIndex: 1);
    AudioLibrary.i.books.add(book);
    Player.i.book = book;
    addTearDown(() { AudioLibrary.i.books.remove(book); Player.i.book = null; });
    await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.dark, Settings.i),
      home: FreeAudiobookScreen(book: FreeAudiobook(source: 'librivox', key: 'free-fixture', title: 'Free book'),
        loadTracks: () async => tracks)));
    await tester.pumpAndSettle();
    final accent = Tokens.of(tester.element(find.text('Second chapter'))).accentText;
    expect(tester.widget<Text>(find.text('Second chapter')).style?.color, accent);
    book.trackIndex = 0;
    await Player.i.seek(Duration.zero);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text('First chapter')).style?.color, accent);
    expect(tester.widget<Text>(find.text('Second chapter')).style?.color, isNot(accent));
    await tester.pump(const Duration(seconds: 1));
  });
}
