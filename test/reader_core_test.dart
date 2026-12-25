import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/models/doc.dart';
import 'package:booktok/screens/reader/block_view.dart';
import 'package:booktok/widgets/reader_hud_widgets.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: buildTheme(Brightness.dark, Settings.i),
      home: Scaffold(body: child),
    );
  }

  group('Reader HUD Widgets', () {
    testWidgets('ReaderTopBar renders title, chapter and handles callbacks', (tester) async {
      var backTapped = false;
      var bookmarkTapped = false;
      var searchTapped = false;
      var contentsTapped = false;
      var aiTapped = false;

      await tester.pumpWidget(
        wrap(
          ReaderTopBar(
            title: 'Moby Dick',
            chapterTitle: 'Chapter 1: Loomings',
            onBack: () => backTapped = true,
            onBookmark: () => bookmarkTapped = true,
            isBookmarked: false,
            onSearch: () => searchTapped = true,
            onContents: () => contentsTapped = true,
            aiButton: IconButton(
              tooltip: 'AI',
              icon: const Icon(LucideIcons.sparkles),
              onPressed: () => aiTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Moby Dick'), findsOneWidget);
      expect(find.text('Chapter 1: Loomings'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.arrowLeft));
      expect(backTapped, isTrue);

      await tester.tap(find.byIcon(LucideIcons.bookmark));
      expect(bookmarkTapped, isTrue);

      await tester.tap(find.byIcon(LucideIcons.search));
      expect(searchTapped, isTrue);

      await tester.tap(find.byIcon(LucideIcons.list));
      expect(contentsTapped, isTrue);

      await tester.tap(find.byIcon(LucideIcons.sparkles));
      expect(aiTapped, isTrue);
    });

    testWidgets('ReaderBottomPanel renders scrubber and 5 quick controls', (tester) async {
      var typeTapped = false;
      var appTapped = false;
      var listenTapped = false;
      var autoTapped = false;
      var moreTapped = false;

      await tester.pumpWidget(
        wrap(
          ReaderBottomPanel(
            progress: 0.42,
            scrubberLabel: 'Chapter 1 · 42.0% · 2h 3m left',
            onProgressChanged: (_) {},
            onProgressChangeEnd: (_) {},
            onTypeSheet: () => typeTapped = true,
            onAppearanceSheet: () => appTapped = true,
            onListenSheet: () => listenTapped = true,
            onAutoScroll: () => autoTapped = true,
            onMoreSheet: () => moreTapped = true,
            autoScrollActive: false,
            listenActive: false,
          ),
        ),
      );

      expect(find.text('Chapter 1 · 42.0% · 2h 3m left'), findsOneWidget);
      expect(find.text('Type'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Listen'), findsOneWidget);
      expect(find.text('Auto'), findsOneWidget);
      expect(find.text('More'), findsOneWidget);

      await tester.tap(find.text('Type'));
      expect(typeTapped, isTrue);

      await tester.tap(find.text('Appearance'));
      expect(appTapped, isTrue);

      await tester.tap(find.text('Listen'));
      expect(listenTapped, isTrue);

      await tester.tap(find.text('Auto'));
      expect(autoTapped, isTrue);

      await tester.tap(find.text('More'));
      expect(moreTapped, isTrue);
    });

    testWidgets('ReaderFooterLine formats reflowable percent and real PDF page numbers', (tester) async {
      final epubBook = Book(id: '1', title: 'Great Expectations', format: BookFormat.epub, path: '');
      final pdfBook = Book(id: '2', title: 'Compiler Principles', format: BookFormat.pdf, path: '');

      final sampleDoc = ParsedDoc(
        blocks: [
          const Block(BlockType.paragraph, text: 'Intro', page: 0),
          const Block(BlockType.paragraph, text: 'Para 1', page: 0),
          const Block(BlockType.paragraph, text: 'Para 2', page: 1),
          const Block(BlockType.paragraph, text: 'Para 3', page: 41),
        ],
        pageCount: 100,
        toc: [],
      );

      // 1. Reflowable test
      await tester.pumpWidget(
        wrap(
          Stack(
            children: [
              ReaderFooterLine(
                book: epubBook,
                doc: sampleDoc,
                currentBlock: 3,
                progress: 0.654,
                showClock: false,
              ),
            ],
          ),
        ),
      );

      // Focus-mode footer is "Chapter · % · time left" only; no book title.
      expect(find.text('Great Expectations'), findsNothing);
      expect(find.text('65.4%'), findsOneWidget);

      // 2. PDF real page number test (page 41 -> page 42)
      await tester.pumpWidget(
        wrap(
          Stack(
            children: [
              ReaderFooterLine(
                book: pdfBook,
                doc: sampleDoc,
                currentBlock: 3,
                progress: 0.42,
                showClock: false,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Compiler Principles'), findsNothing);
      expect(find.text('p. 42 / 100'), findsOneWidget);
    });

    testWidgets('ReaderTtsPill renders controls and handles callbacks', (tester) async {
      var playPauseTapped = false;
      var speedTapped = false;
      var stopTapped = false;

      await tester.pumpWidget(
        wrap(
          ReaderTtsPill(
            playing: true,
            speed: 1.25,
            onPlayPause: () => playPauseTapped = true,
            onSpeed: () => speedTapped = true,
            onStop: () => stopTapped = true,
          ),
        ),
      );

      expect(find.byIcon(LucideIcons.pause), findsOneWidget);
      expect(find.text('1.3x'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.pause));
      expect(playPauseTapped, isTrue);

      await tester.tap(find.text('1.3x'));
      expect(speedTapped, isTrue);

      await tester.tap(find.byIcon(LucideIcons.x));
      expect(stopTapped, isTrue);
    });

    testWidgets('ReaderGoalBanner displays message and handles dismiss', (tester) async {
      var dismissed = false;

      await tester.pumpWidget(
        wrap(
          ReaderGoalBanner(onDismiss: () => dismissed = true),
        ),
      );

      expect(find.text('Daily goal reached'), findsOneWidget);
      expect(find.byIcon(LucideIcons.circleCheck), findsOneWidget);

      await tester.tap(find.text('Daily goal reached'));
      expect(dismissed, isTrue);
    });

    test('readerScrubberLine joins non-empty parts with middle dots', () {
      expect(
        readerScrubberLine(chapter: 'Chapter 1', percent: '0.3%', timeLeft: '20h 6m left'),
        'Chapter 1 · 0.3% · 20h 6m left',
      );
      expect(readerScrubberLine(percent: '12.0%', timeLeft: '5m left'), '12.0% · 5m left');
    });

    test('displayBullets maps Symbol-font bullets to U+2022 without changing length', () {
      const raw = 'a bc';
      final out = displayBullets(raw);
      expect(out, 'a• b•c');
      expect(out.length, raw.length);
      expect(displayBullets('plain text'), 'plain text');
    });
  });
}
