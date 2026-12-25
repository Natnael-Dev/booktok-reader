import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:booktok/core/glass.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/screens/home_screen.dart';
import 'package:booktok/services/audio.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/widgets/heatmap_grid.dart';

Widget wrapWithTheme(Widget child, {TextScaler? textScaler}) {
  return MaterialApp(
    theme: ThemeData.dark().copyWith(
      extensions: const [Tokens()],
    ),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 900),
        textScaler: textScaler ?? TextScaler.noScaling,
      ),
      child: child,
    ),
  );
}

void main() {
  setUp(() {
    Library.i.books.clear();
    AudioLibrary.i.books.clear();
    Library.i.sessions.clear();
  });

  testWidgets('HomeScreen renders empty state, wordmark, streak tiles, and heatmap when library empty', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('BookTok'), findsOneWidget);
    expect(find.text('Ready for a few pages?'), findsOneWidget);
    expect(find.byKey(const Key('home_mascot_container')), findsOneWidget);
    expect(find.text('Streak'), findsOneWidget);
    expect(find.text('0d'), findsOneWidget);
    expect(find.text('Active days'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('0m'), findsOneWidget);
    expect(find.text('Add your first book'), findsOneWidget);
    expect(find.byType(HeatmapGrid), findsOneWidget);
  });

  testWidgets('HomeScreen renders ContinueReadingCard with book when library has books', (tester) async {
    final book = Book(
      id: 'test_book_1',
      title: 'Dune Messiah',
      author: 'Frank Herbert',
      format: BookFormat.epub,
      path: '/path/dune.epub',
      progress: 0.42,
      lastOpenedAt: DateTime.now(),
    );
    Library.i.books.add(book);

    await tester.pumpWidget(wrapWithTheme(const HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Currently reading'), findsOneWidget);
    expect(find.text('Dune Messiah'), findsWidgets);
    expect(find.text('Frank Herbert'), findsWidgets);
    expect(find.text('42% complete'), findsOneWidget);
    expect(find.text('Resume reading'), findsOneWidget);
    expect(find.byKey(const Key('home_goal_progress_ring')), findsOneWidget);
  });

  testWidgets('HomeScreen renders ContinueReadingCard with audiobook when audiobook is active', (tester) async {
    final audiobook = Audiobook(
      id: 'test_audio_1',
      title: 'Project Hail Mary',
      author: 'Andy Weir',
      narrator: 'Ray Porter',
      source: 'local',
      tracks: [
        AudioTrack(title: 'Chapter 1', path: '/local/track1.mp3', ms: 100000),
      ],
      trackIndex: 0,
      positionMs: 15000,
      lastPlayedAt: DateTime.now(),
    );
    AudioLibrary.i.books.add(audiobook);

    await tester.pumpWidget(wrapWithTheme(const HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Currently listening'), findsOneWidget);
    expect(find.text('Project Hail Mary'), findsWidgets);
    expect(find.text('Andy Weir'), findsWidgets);
    expect(find.text('15% complete'), findsOneWidget);
    expect(find.text('Resume listening'), findsOneWidget);
  });

  testWidgets('stat icons use accentText color #5B8DFF', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const HomeScreen()));
    await tester.pumpAndSettle();

    final flameFinder = find.byIcon(LucideIcons.flame);
    expect(flameFinder, findsOneWidget);
    final iconWidget = tester.widget<Icon>(flameFinder);
    expect(iconWidget.color, equals(const Color(0xFF5B8DFF)));
  });

  testWidgets('HomeScreen scales gracefully under 1.3x text scaling', (tester) async {
    final book = Book(
      id: 'test_book_scale',
      title: 'Foundation and Empire',
      author: 'Isaac Asimov',
      format: BookFormat.epub,
      path: '/path/foundation.epub',
      progress: 0.75,
      lastOpenedAt: DateTime.now(),
    );
    Library.i.books.add(book);

    await tester.pumpWidget(
      wrapWithTheme(
        const HomeScreen(),
        textScaler: const TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Currently reading'), findsOneWidget);
    expect(find.text('Foundation and Empire'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stats share one soft card holding the three columns', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const HomeScreen()));
    await tester.pumpAndSettle();

    final statsCard = find.byKey(const Key('home_stats_card'));
    expect(statsCard, findsOneWidget);
    expect(find.byType(GlassCard), findsWidgets);
    for (final label in ['Streak', 'Active days', 'This week']) {
      expect(find.descendant(of: statsCard, matching: find.text(label)), findsOneWidget);
    }
    // Exactly one GlassCard wraps the stat labels.
    expect(find.ancestor(of: find.text('Active days'), matching: find.byType(GlassCard)), findsOneWidget);
  });

  testWidgets('empty library offers Add a book and Browse free books, and the brand row shows the app icon', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Add a book'), findsOneWidget);
    expect(find.text('Browse free books'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/brand/app_icon.png',
      ),
      findsOneWidget,
    );
  });

  testWidgets('recently added shows format labels; other items are 44dp text links; See all is 44dp', (tester) async {
    Library.i.books.addAll([
      Book(
        id: 'h1',
        title: 'Main Book',
        author: 'Author A',
        format: BookFormat.epub,
        path: '/a.epub',
        progress: 0.5,
        lastOpenedAt: DateTime.now(),
      ),
      Book(
        id: 'h2',
        title: 'Other One',
        author: 'Author B',
        format: BookFormat.pdf,
        path: '/b.pdf',
        progress: 0.2,
        lastOpenedAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      Book(
        id: 'h3',
        title: 'Other Two',
        author: 'Author C',
        format: BookFormat.docx,
        path: '/c.docx',
        progress: 0.3,
        lastOpenedAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
    ]);

    await tester.pumpWidget(wrapWithTheme(const HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('EPUB'), findsOneWidget);
    expect(find.text('PDF'), findsOneWidget);
    expect(find.text('DOCX'), findsOneWidget);
    expect(find.text('Also in progress ·'), findsOneWidget);

    // The link lives inside the "Also in progress" Wrap; covers and carousel titles do not.
    final link = find.descendant(of: find.byType(Wrap), matching: find.text('Other One'));
    expect(link, findsOneWidget);
    final linkBox = find.ancestor(of: link, matching: find.byType(GestureDetector)).first;
    expect(tester.getSize(linkBox).height, greaterThanOrEqualTo(44));

    final seeAllBox = find.ancestor(of: find.text('See all'), matching: find.byType(GestureDetector)).first;
    expect(tester.getSize(seeAllBox).height, greaterThanOrEqualTo(44));
  });
}
