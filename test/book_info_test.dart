import 'dart:io';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/screens/book_detail.dart';
import 'package:booktok/screens/book_info_screen.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/services/metadata.dart';
import 'package:booktok/services/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Settings.i.autoFetchMetadata = false;
    Settings.i.keepAwake = false;
    Storage.data = Directory.systemTemp.createTempSync('book_info_data_test');
    Storage.cache = Directory.systemTemp.createTempSync('book_info_cache_test');
    Library.i.books.clear();
    Library.i.saved.clear();
  });

  Widget testApp(Widget child) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(
        extensions: const [Tokens()],
      ),
      home: child,
    );
  }

  group('Book Info & Detail Screens', () {
    testWidgets('More applies the selected metadata record to the library book', (tester) async {
      tester.view..physicalSize = const Size(720, 1600)..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final book = Book(id: 'edit-metadata', title: 'Old title', format: BookFormat.epub, path: '/local/book.epub');
      Library.i.books.add(book);
      await tester.pumpWidget(testApp(BookDetail(book: book)));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(LucideIcons.ellipsis));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit metadata & cover'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      Navigator.of(tester.element(find.byType(TextField))).pop(BookInfo(
        title: 'Chosen title', author: 'Chosen author', description: 'Chosen description', pageCount: 123));
      await tester.pumpAndSettle();
      expect(book.title, 'Chosen title');
      expect(book.author, 'Chosen author');
      expect(book.description, 'Chosen description');
      expect(book.pageCount, 123);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('BookDetail renders hero, pills, actions, abstract and telemetry', (tester) async {
      tester.view
        ..physicalSize = const Size(720, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final book = Book(
        id: 'test-lib-book',
        title: 'Frankenstein',
        author: 'Mary Shelley',
        format: BookFormat.epub,
        path: '/tmp/test.epub',
        year: '1818',
        pageCount: 280,
        fileSize: 1048576 * 2,
        description: 'The story of Victor Frankenstein and his monster.',
      );

      await tester.pumpWidget(testApp(BookDetail(book: book)));
      await tester.pumpAndSettle();

      // Title & Author
      expect(find.text('Frankenstein'), findsWidgets);
      expect(find.text('Mary Shelley'), findsWidgets);

      // Metadata pills
      expect(find.text('EPUB'), findsOneWidget);
      expect(find.text('1818'), findsOneWidget);
      expect(find.text('280 pages'), findsOneWidget);
      expect(find.text('2.0 MB'), findsOneWidget);

      // Actions
      expect(find.text('Read now'), findsOneWidget);
      expect(find.text('Notes'), findsOneWidget);
      expect(find.byIcon(LucideIcons.sparkles), findsOneWidget);
      expect(find.byIcon(LucideIcons.ellipsis), findsOneWidget);

      // Abstract
      expect(find.text('Abstract'), findsOneWidget);
      expect(find.textContaining('Victor Frankenstein'), findsOneWidget);

      // Telemetry
      expect(find.text('Reading activity'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      expect(find.text('Sessions'), findsOneWidget);
    });

    testWidgets('BookDetail notes button opens sheet and persists note', (tester) async {
      tester.view
        ..physicalSize = const Size(720, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final book = Book(
        id: 'test-lib-book-2',
        title: 'Dracula',
        author: 'Bram Stoker',
        format: BookFormat.epub,
        path: '/tmp/dracula.epub',
        notes: '',
      );
      Library.i.books.add(book);
      addTearDown(() => Library.i.books.remove(book));

      await tester.pumpWidget(testApp(BookDetail(book: book)));
      await tester.pumpAndSettle();

      // Tap Notes button
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();

      // Verify notes sheet is open
      expect(find.text('Add your thoughts, key insights, or quotes...'), findsOneWidget);

      // Enter note
      await tester.enterText(find.byType(TextField), 'Memorable epistolary format.');
      await tester.pumpAndSettle();

      // Tap Save
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(book.notes, 'Memorable epistolary format.');
    });

    testWidgets('BookInfoScreen renders catalogue book per Books_Info.png', (tester) async {
      tester.view
        ..physicalSize = const Size(720, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final info = BookInfo(
        key: 'gut-84',
        title: 'Frankenstein',
        author: 'Mary Wollstonecraft Shelley',
        year: '1818',
        pageCount: 220,
        downloadUrl: 'https://example.com/frankenstein.epub',
        description: 'Victor Frankenstein discovers how to generate life.',
        source: 'Project Gutenberg',
      );

      await tester.pumpWidget(testApp(BookInfoScreen(info: info)));
      await tester.pumpAndSettle();

      // Title & Author
      expect(find.text('Frankenstein'), findsWidgets);
      expect(find.text('Mary Wollstonecraft Shelley'), findsWidgets);

      // Pills
      expect(find.text('Free EPUB'), findsOneWidget);
      expect(find.text('1818'), findsWidgets);
      expect(find.text('220 pages'), findsWidgets);

      // Actions
      expect(find.text('Read now'), findsOneWidget);
      expect(find.text('Notes'), findsOneWidget);
      expect(find.byIcon(LucideIcons.sparkles), findsOneWidget);
      expect(find.byIcon(LucideIcons.ellipsis), findsOneWidget);
      // Save lives in the More sheet, not the action row.
      expect(find.byIcon(LucideIcons.bookmarkCheck), findsNothing);

      // Abstract & Details
      expect(find.text('Abstract'), findsOneWidget);
      expect(find.textContaining('discover'), findsOneWidget);
      expect(find.text('Details'), findsOneWidget);
      expect(find.text('Project Gutenberg'), findsOneWidget);
    });

    testWidgets('BookInfoScreen More sheet saves the book; empty abstract reads clearly', (tester) async {
      tester.view
        ..physicalSize = const Size(720, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final info = BookInfo(
        key: 'gut-99',
        title: 'Carmilla',
        author: 'Sheridan Le Fanu',
        downloadUrl: 'https://example.com/carmilla.epub',
      );

      await tester.pumpWidget(testApp(BookInfoScreen(info: info)));
      await tester.pumpAndSettle();

      expect(find.text('No description available'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.ellipsis));
      await tester.pumpAndSettle();

      expect(find.text('Save to your list'), findsOneWidget);
      expect(find.text('Share card'), findsOneWidget);

      await tester.tap(find.text('Save to your list'));
      await tester.pumpAndSettle();
      expect(Library.i.isSaved('gut-99'), isTrue);
    });

    testWidgets('BookDetail More sheet rates with five stars and keeps legacy values', (tester) async {
      tester.view
        ..physicalSize = const Size(720, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final book = Book(
        id: 'test-lib-book-rating',
        title: 'Persuasion',
        author: 'Jane Austen',
        format: BookFormat.epub,
        path: '/tmp/persuasion.epub',
        rating: 4,
      );
      Library.i.books.add(book);
      addTearDown(() => Library.i.books.remove(book));

      await tester.pumpWidget(testApp(BookDetail(book: book)));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(LucideIcons.ellipsis));
      await tester.pumpAndSettle();

      // Legacy value 4 is kept as-is until the user taps.
      expect(book.rating, 4);
      expect(find.text('Reading status'), findsOneWidget);
      expect(find.text('Delete from library'), findsOneWidget);

      // Third star on the 0-5 scale sets 3; tapping the same star clears it.
      await tester.tap(find.byIcon(LucideIcons.star).at(2));
      await tester.pumpAndSettle();
      expect(book.rating, 3);

      await tester.tap(find.byIcon(LucideIcons.star).at(2));
      await tester.pumpAndSettle();
      expect(book.rating, 0);

      // Library.touch persists on a 400 ms debounce; let it finish.
      await tester.pump(const Duration(seconds: 1));
    });
  });
}
