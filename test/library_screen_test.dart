import 'dart:io';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/screens/library_screen.dart';
import 'package:booktok/services/audio.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/services/podcasts.dart';
import 'package:booktok/services/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: ThemeData.dark().copyWith(
      extensions: const [Tokens()],
    ),
    home: MediaQuery(
      data: const MediaQueryData(
        size: Size(400, 900),
      ),
      child: Material(child: child),
    ),
  );
}

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Storage.data = Directory.systemTemp.createTempSync('library_test');
    Library.i.books.clear();
    Library.i.saved.clear();
    Library.i.folders.clear();
    AudioLibrary.i.books.clear();
    Podcasts.i.subscriptions.clear();
  });

  testWidgets('LibraryScreen renders header, chips, and empty state when empty', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const LibraryScreen()));
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Library'), findsOneWidget);
    expect(find.byIcon(LucideIcons.folder), findsOneWidget);
    expect(find.byIcon(LucideIcons.plus), findsOneWidget);

    // 2. Chips rail
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Books'), findsOneWidget);
    expect(find.text('Audiobooks'), findsOneWidget);
    expect(find.text('Podcasts'), findsOneWidget);

    // 3. Empty state
    expect(find.text('Your shelf is clear'), findsOneWidget);
    expect(find.text('Import files'), findsOneWidget);
    expect(find.text('Find books'), findsOneWidget);
  });

  testWidgets('LibraryScreen renders book cards in grid view by default', (tester) async {
    Settings.i.libraryGrid = true;
    Library.i.books.add(Book(
      id: 'book_1',
      title: 'Neuromancer',
      author: 'William Gibson',
      format: BookFormat.epub,
      path: '/path/neuro.epub',
      progress: 0.34,
      status: ReadStatus.reading,
    ));
    Library.i.books.add(Book(
      id: 'book_2',
      title: 'Snow Crash',
      author: 'Neal Stephenson',
      format: BookFormat.pdf,
      path: '/path/snow.pdf',
      progress: 1.0,
      status: ReadStatus.finished,
    ));

    await tester.pumpWidget(wrapWithTheme(const LibraryScreen()));
    await tester.pumpAndSettle();

    // Secondary bar item count
    expect(find.text('2 books'), findsOneWidget);

    // Book titles and authors (appear on GeneratedCover and on the card)
    expect(find.text('Neuromancer'), findsNWidgets(2));
    // Grid tiles show "author · format"
    expect(find.textContaining('William Gibson'), findsNWidgets(2));
    expect(find.text('Neuromancer'), findsNWidgets(2));
    expect(find.text('Snow Crash'), findsNWidgets(2));
    expect(find.textContaining('Neal Stephenson'), findsNWidgets(2));

    // Sort control
    expect(find.text('Recent'), findsOneWidget);

    // Grid toggle button exists
    expect(find.byIcon(LucideIcons.list), findsOneWidget);
  });

  testWidgets('LibraryScreen keeps collections out of the body and offers them in the filter sheet', (tester) async {
    Library.i.addFolder('Classics');
    Library.i.addFolder('Sci-Fi');
    Library.i.books.add(Book(
      id: 'book_coll_1',
      title: 'Solaris',
      author: 'Stanislaw Lem',
      format: BookFormat.epub,
      path: '/path/solaris.epub',
      progress: 0,
      status: ReadStatus.unread,
    ));

    await tester.pumpWidget(wrapWithTheme(const LibraryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Classics'), findsNothing);
    expect(find.text('Sci-Fi'), findsNothing);

    await tester.tap(find.byIcon(LucideIcons.slidersHorizontal));
    await tester.pumpAndSettle();

    expect(find.text('Classics'), findsOneWidget);
    expect(find.text('Sci-Fi'), findsOneWidget);
  });

  testWidgets('Audiobooks segment hides the book grid', (tester) async {
    Library.i.books.add(Book(
      id: 'book_seg_1',
      title: 'Dune',
      author: 'Frank Herbert',
      format: BookFormat.epub,
      path: '/path/dune.epub',
      progress: 0,
      status: ReadStatus.unread,
    ));

    await tester.pumpWidget(wrapWithTheme(const LibraryScreen()));
    await tester.pumpAndSettle();
    expect(find.text('1 book'), findsOneWidget);

    await tester.tap(find.text('Audiobooks'));
    await tester.pumpAndSettle();

    expect(find.text('1 book'), findsNothing);
    expect(find.text('Dune'), findsNothing);
  });

  testWidgets('Sort control opens a sheet with the sort options', (tester) async {
    Library.i.books.add(Book(
      id: 'book_sort_1',
      title: 'Dune',
      author: 'Frank Herbert',
      format: BookFormat.epub,
      path: '/path/dune.epub',
      progress: 0,
      status: ReadStatus.unread,
    ));

    await tester.pumpWidget(wrapWithTheme(const LibraryScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Recent'));
    await tester.pumpAndSettle();

    expect(find.text('Sort by'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Author'), findsOneWidget);
  });

  testWidgets('LibraryScreen switches to list view when toggled', (tester) async {
    Settings.i.libraryGrid = false; // Set list view
    Library.i.books.add(Book(
      id: 'book_list_1',
      title: 'Solaris',
      author: 'Stanislaw Lem',
      format: BookFormat.epub,
      path: '/path/solaris.epub',
      progress: 0.50,
      status: ReadStatus.reading,
    ));

    await tester.pumpWidget(wrapWithTheme(const LibraryScreen()));
    await tester.pumpAndSettle();

    // Appears on GeneratedCover and on list tile
    expect(find.text('Solaris'), findsNWidgets(2));
    expect(find.text('Stanislaw Lem · EPUB'), findsOneWidget);
    expect(find.text('50%'), findsNWidgets(2));
  });

  testWidgets('a deleted collection clears the filter instead of showing an empty state', (tester) async {
    final classics = Library.i.addFolder('Classics');
    Library.i.books.add(Book(
      id: 'book_del_1',
      title: 'Dune',
      author: 'Frank Herbert',
      format: BookFormat.epub,
      path: '/path/dune.epub',
      progress: 0,
      status: ReadStatus.unread,
    ));

    await tester.pumpWidget(wrapWithTheme(const LibraryScreen()));
    await tester.pumpAndSettle();

    // Filter by a collection the book is not in: the filtered empty state shows.
    await tester.tap(find.byIcon(LucideIcons.slidersHorizontal));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.text('No books match your filter'), findsOneWidget);

    // Delete the collection: the filter clears and the book is shown again.
    Library.i.deleteFolder(classics);
    await tester.pump(const Duration(seconds: 1)); // let the persist debounce finish
    await tester.pumpAndSettle();

    expect(find.text('No books match your filter'), findsNothing);
    expect(find.text('1 book'), findsOneWidget);
  });
}
