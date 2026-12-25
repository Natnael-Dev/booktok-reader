import 'dart:io';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/screens/player_screen.dart';
import 'package:booktok/screens/player_widgets.dart';
import 'package:booktok/services/audio.dart';
import 'package:booktok/services/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Storage.data = Directory.systemTemp.createTempSync('player_completion');
    Storage.cache = Directory.systemTemp.createTempSync('player_completion_cache');
  });
  tearDown(() { Player.i.setSleep(null); Player.i.book = null; });
  testWidgets('actual player uses shared speed and sleep sheets including ten minutes', (tester) async {
    tester.view..physicalSize = const Size(360, 1000)..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final book = Audiobook(id: 'player-completion', title: 'Book', tracks: [
      AudioTrack(title: 'Chapter', path: '/local/chapter.mp3', ms: 600000),
    ]);
    Player.i.book = book;
    await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.dark, Settings.i), home: const PlayerScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('1.0×'), 150);
    await tester.tap(find.text('1.0×'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerSpeedSheet), findsOneWidget);
    final slider = tester.widget<Slider>(find.descendant(of: find.byType(PlayerSpeedSheet), matching: find.byType(Slider)));
    expect(slider.divisions, 25);
    slider.onChanged!(1.27);
    await tester.pumpAndSettle();
    expect(book.speed, 1.3);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sleep'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerSleepSheet), findsOneWidget);
    await tester.tap(find.text('10m'));
    await tester.pumpAndSettle();
    expect(Player.i.sleepAt, isNotNull);
    expect(Player.i.sleepAt!.difference(DateTime.now()).inMinutes, inInclusiveRange(9, 10));
    Player.i.setSleep(null);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('long player clock values fit a narrow phone at 2x', (tester) async {
    tester.view..physicalSize = const Size(320, 800)..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.dark, Settings.i),
      home: MediaQuery(data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: Scaffold(body: PlayerDualProgress(position: const Duration(hours: 10),
          duration: const Duration(hours: 30), totalRemaining: const Duration(hours: 50), onSeek: (_) {})))));
    expect(tester.takeException(), isNull);
  });

  testWidgets('player More notes retain timestamp seeking', (tester) async {
    tester.view..physicalSize = const Size(720, 1600)..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final book = Audiobook(id: 'note-seek', title: 'Book with notes', tracks: [
      AudioTrack(title: 'Chapter', path: '/local/chapter.mp3', ms: 600000),
    ], mark: UserMark(notes: [AudioNote(text: 'Return here', track: 0, ms: 45000)]));
    Player.i.book = book;
    await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.dark, Settings.i), home: const PlayerScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.moreHorizontal));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notes 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Return here'));
    await tester.pumpAndSettle();
    expect(book.positionMs, 45000);
    expect(Player.i.position, const Duration(seconds: 45));
    await tester.pump(const Duration(seconds: 1));
  });
}
