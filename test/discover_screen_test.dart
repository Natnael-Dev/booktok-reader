import 'dart:convert';
import 'dart:io';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/screens/discover_screen.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/services/metadata.dart';
import 'package:booktok/services/storage.dart';
import 'package:booktok/widgets/find_book_card.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Storage.data = Directory.systemTemp.createTempSync('discover_test');
    Storage.cache = Directory(p.join(Storage.data.path, 'cache'))..createSync(recursive: true);
    Library.i.books.clear();
    Library.i.saved.clear();
    Library.i.folders.clear();
  });

  Widget buildApp(Widget child) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(
        extensions: const [Tokens()],
      ),
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(400, 1200),
        ),
        child: Material(child: child),
      ),
    );
  }

  // ApiCache keeps each answer under sha1(url) in cache/api. Seeding that file
  // stands in for the network, so the screen loads fixture data offline.
  void seedApi(String url, Object json) {
    final dir = Directory(p.join(Storage.cache.path, 'api'))..createSync(recursive: true);
    File(p.join(dir.path, sha1.convert(utf8.encode(url)).toString())).writeAsStringSync(jsonEncode(json));
  }

  Map<String, Object> gutendex(List<Map<String, Object>> books) => {
        'results': [
          for (final b in books)
            {
              'id': b['id']!,
              'title': b['title']!,
              'authors': [
                {'name': b['author']!},
              ],
              'formats': {
                'application/epub+zip': 'https://example.org/${b['id']}.epub',
                'image/jpeg': 'https://example.org/${b['id']}.jpg',
              },
              'summaries': <String>[],
              'subjects': <String>[],
            },
        ],
      };

  Map<String, Object> openLibrary(List<Map<String, String>> books) => {
        'docs': [
          for (final b in books) {'key': b['key']!, 'title': b['title']!, 'author_name': [b['author']!]},
        ],
      };

  String openLibraryUrl(String query) =>
      'https://openlibrary.org/search.json?q=${Uri.encodeQueryComponent(query)}&limit=30'
      '&fields=key,title,author_name,first_publish_year,isbn,cover_i,subject,number_of_pages_median,publisher';

  /// Seeds every shelf: "classics", "popular" and each rotating topic keyword.
  void seedShelves() {
    seedApi('https://gutendex.com/books/?topic=classics',
        gutendex([{'id': 1, 'title': 'Classic Title', 'author': 'Jane Austen'}]));
    seedApi(openLibraryUrl('subject:"popular"'),
        openLibrary([{'key': '/works/popular1', 'title': 'Popular Title', 'author': 'Ann Writer'}]));
    for (final k in Metadata.keywords) {
      seedApi('https://gutendex.com/books/?topic=${Uri.encodeQueryComponent(k.toLowerCase())}',
          gutendex([{'id': 9, 'title': 'Topic Title', 'author': 'Tom Topic'}]));
    }
  }

  /// Lets the real file reads behind the catalogue calls finish, then rebuilds.
  /// Not pumpAndSettle: the skeleton shimmer never settles.
  Future<void> settleIo(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settleIo(tester);
    // Flush the search-history save debounce so no timer outlives the test.
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('DiscoverScreen renders header, search box, caption and offline shelves', (tester) async {
    await tester.pumpWidget(buildApp(const DiscoverScreen()));
    await settleIo(tester);

    // Title Find books
    expect(find.text('Find books'), findsOneWidget);

    // Search box hint and caption
    expect(find.text('Search books and authors'), findsOneWidget);
    expect(find.text('Free classics and the Open Library catalogue'), findsOneWidget);

    // No network in tests: the shelves fall back to the offline state with Retry
    expect(find.text("Can't reach the catalogue"), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('loaded shelves show Free classics, Popular and See all links', (tester) async {
    seedShelves();

    await tester.pumpWidget(buildApp(const DiscoverScreen()));
    await settleIo(tester);

    expect(find.text('Free classics'), findsOneWidget);
    expect(find.text('Popular'), findsOneWidget);
    expect(find.text('See all'), findsWidgets);
    expect(find.text('Classic Title'), findsWidgets);
    expect(find.text('Popular Title'), findsWidgets);
    expect(find.text("Can't reach the catalogue"), findsNothing);
  });

  testWidgets('submitting a search shows result rows and merges duplicate titles', (tester) async {
    seedApi('https://gutendex.com/books/?search=dracula',
        gutendex([{'id': 345, 'title': 'Dracula', 'author': 'Bram Stoker'}]));
    seedApi(openLibraryUrl('dracula'), openLibrary([
      {'key': '/works/dracula', 'title': 'Dracula', 'author': 'Bram Stoker'},
      {'key': '/works/returns', 'title': 'Dracula Returns', 'author': 'Someone Else'},
    ]));

    await tester.pumpWidget(buildApp(const DiscoverScreen()));
    await settleIo(tester);
    await search(tester, 'dracula');

    // Shelves are replaced by the results; the duplicate title is merged away
    expect(find.text('Free classics'), findsNothing);
    expect(find.text('Dracula Returns'), findsWidgets);
    expect(find.text('Dracula'), findsWidgets);
    expect(find.text('Free to read'), findsOneWidget);
    expect(find.byType(FindBookCard), findsNothing);
  });

  testWidgets('a search with no matches shows the no-results state', (tester) async {
    seedApi('https://gutendex.com/books/?search=zzqx', gutendex([]));
    seedApi(openLibraryUrl('zzqx'), openLibrary([]));

    await tester.pumpWidget(buildApp(const DiscoverScreen()));
    await settleIo(tester);
    await search(tester, 'zzqx');

    expect(find.text('No books found'), findsOneWidget);
    expect(find.text('Try different keywords, authors, or subjects.'), findsOneWidget);
  });

  testWidgets('clear returns from search results to the shelves', (tester) async {
    seedShelves();
    seedApi('https://gutendex.com/books/?search=dracula', gutendex([]));
    seedApi(openLibraryUrl('dracula'), openLibrary([]));

    await tester.pumpWidget(buildApp(const DiscoverScreen()));
    await settleIo(tester);
    await search(tester, 'dracula');
    expect(find.text('No books found'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await settleIo(tester);

    expect(find.text('No books found'), findsNothing);
    expect(find.text('Free classics'), findsOneWidget);
    expect(find.text('Classic Title'), findsWidgets);
  });

  testWidgets('Saved to read shelf still lists wishlist books while the catalogue is offline', (tester) async {
    Library.i.saved.add(SavedBook(
      key: 'ol_123',
      title: 'Saved Masterpiece',
      author: 'Great Author',
      wanted: true,
    ));

    await tester.pumpWidget(buildApp(const DiscoverScreen()));
    await settleIo(tester);

    // The catalogue is unreachable here, but the saved shelf still renders below it
    expect(find.text("Can't reach the catalogue"), findsOneWidget);
    expect(find.text('Saved to read'), findsOneWidget);
    expect(find.text('Saved Masterpiece'), findsWidgets);
  });

  testWidgets('saved covers show a bookmark and free covers show the pill', (tester) async {
    final saved = BookInfo(title: 'Saved Cover', author: 'A', source: 'openlibrary');
    await tester.pumpWidget(buildApp(Row(
      children: [
        FindBookCard(book: saved, saved: true),
        FindBookCard(book: saved),
      ],
    )));
    await tester.pumpAndSettle();

    expect(find.byIcon(LucideIcons.bookmark), findsOneWidget);
    expect(find.text('Free to read'), findsNothing);
  });

  testWidgets('FindBookCard displays free badge when downloadUrl exists', (tester) async {
    final freeBook = BookInfo(
      title: 'Free Book',
      author: 'Classic Author',
      downloadUrl: 'https://gutenberg.org/epub/1.epub',
      source: 'gutenberg',
    );
    final paidBook = BookInfo(
      title: 'Catalogue Book',
      author: 'Modern Author',
      source: 'openlibrary',
    );

    await tester.pumpWidget(buildApp(Column(
      children: [
        FindBookCard(book: freeBook),
        FindBookCard(book: paidBook),
      ],
    )));
    await tester.pumpAndSettle();

    expect(find.text('Free to read'), findsOneWidget);
    // Title appears on artwork in GeneratedCover and in caption below cover
    expect(find.text('Free Book'), findsNWidgets(2));
    expect(find.text('Catalogue Book'), findsNWidgets(2));
  });
}
