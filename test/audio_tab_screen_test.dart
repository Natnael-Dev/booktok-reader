import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:booktok/services/storage.dart';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/screens/audio_widgets.dart';
import 'package:booktok/screens/audiobooks_screen.dart';
import 'package:booktok/services/audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every connection fails, so the catalogue counts as unreachable.
class _OfflineOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _OfflineClient();
}

class _OfflineClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw const SocketException('offline');
}

Widget _app() => MaterialApp(
      theme: buildTheme(Brightness.dark, Settings.i),
      home: const AudiobooksScreen(),
    );

Audiobook _book() => Audiobook(
      id: 'b1',
      title: 'Dracula',
      author: 'Bram Stoker',
      tracks: [AudioTrack(title: 'Chapter 1', path: '/1.mp3', ms: 3600000)],
      positionMs: 0,
    );

Future<void> _openDiscover(WidgetTester tester) async {
  await tester.tap(find.text('Browse free audiobooks'));
  await tester.pump();
}

/// Lets the real cache I/O and the failing request finish, then redraws.
Future<void> _settleNetwork(WidgetTester tester) async {
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 500)));
  await tester.pump();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    final tmp = await Directory.systemTemp.createTemp('booktok_audio_tab');
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => tmp.path);
    for (final ch in ['xyz.luan/audioplayers', 'xyz.luan/audioplayers.global', 'xyz.luan/audioplayers.global/events', 'xyz.luan/audioplayers/events/booktok-audiobooks', 'flutter_tts', 'booktok/power']) {
      m.setMockMethodCallHandler(MethodChannel(ch), (_) async => null);
    }
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    await Storage.init();
  });

  setUp(() {
    HttpOverrides.global = _OfflineOverrides();
    AudioLibrary.i.books.clear();
  });

  tearDown(() {
    HttpOverrides.global = null;
    AudioLibrary.i.books.clear();
  });

  testWidgets('Browse free audiobooks switches to Discover', (tester) async {
    await tester.pumpWidget(_app());
    expect(find.text('No audio yet'), findsOneWidget);

    await _openDiscover(tester);
    expect(find.text('Free public-domain audiobooks read by volunteers'), findsOneWidget);
    expect(find.text('No audio yet'), findsNothing);
    await _settleNetwork(tester);
  });

  testWidgets('Discover shows a skeleton list while loading', (tester) async {
    await tester.pumpWidget(_app());
    await _openDiscover(tester);

    expect(find.byType(AudioRowSkeleton), findsWidgets);
    await _settleNetwork(tester);
  });

  testWidgets('Discover offline shows an error state with Retry that searches again', (tester) async {
    await tester.pumpWidget(_app());
    await _openDiscover(tester);
    await _settleNetwork(tester);

    expect(find.text('Couldn’t reach the catalogue'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.byType(AudioRowSkeleton), findsWidgets);
    await _settleNetwork(tester);
    expect(find.text('Couldn’t reach the catalogue'), findsOneWidget);
  });

  testWidgets('sort and favourites sheet updates the shelf', (tester) async {
    AudioLibrary.i.books.add(_book());
    await tester.pumpWidget(_app());

    expect(find.text('Shelf · 1'), findsOneWidget);
    expect(find.text('Sort: Recent'), findsOneWidget);

    await tester.tap(find.text('Sort: Recent'));
    await tester.pumpAndSettle();
    expect(find.text('Sort and filter'), findsOneWidget);

    await tester.tap(find.text('Title'));
    await tester.pumpAndSettle();
    expect(find.text('Sort: Title'), findsOneWidget);

    await tester.tap(find.text('Favourites only'));
    await tester.pumpAndSettle();
    expect(find.text('Favourites · 0'), findsOneWidget);
    expect(find.text('No favourites yet'), findsOneWidget);
  });
}
