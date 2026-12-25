import 'dart:io';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/screens/folders_screen.dart';
import 'package:booktok/services/audio.dart';
import 'package:booktok/services/folders.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/services/podcasts.dart';
import 'package:booktok/services/storage.dart';
import 'package:booktok/widgets/collection_palette.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Storage.data = Directory.systemTemp.createTempSync('collections_widget_test');
    Library.i.books.clear();
    Library.i.saved.clear();
    Library.i.folders.clear();
    AudioLibrary.i.books.clear();
    Podcasts.i.subscriptions.clear();
    Podcasts.i.showFolders.clear();
  });

  Widget buildApp(Widget child) {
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

  testWidgets('Collections screen renders header, segments, favourites, collections, and unfiled', (tester) async {
    final f1 = Library.i.addFolder('Philosophy', color: CollectionPalette.colors[0].toARGB32());
    Library.i.addFolder('Science', color: CollectionPalette.colors[1].toARGB32());

    Library.i.books.add(Book(id: 'b1', title: 'Republic', author: 'Plato', format: BookFormat.epub, path: '', folderIds: [f1.id], favorite: true));
    Library.i.books.add(Book(id: 'b2', title: 'Unfiled Book', author: 'Unknown', format: BookFormat.epub, path: ''));

    await tester.pumpWidget(buildApp(const FoldersScreen()));
    await tester.pumpAndSettle();

    // Title Collections
    expect(find.text('Collections'), findsOneWidget);

    // Segmented items
    expect(find.text('Books'), findsOneWidget);
    expect(find.text('Audio'), findsOneWidget);
    expect(find.text('Podcasts'), findsOneWidget);

    // Favourites card
    expect(find.text('Favourites'), findsOneWidget);

    // Collections
    expect(find.text('Philosophy'), findsOneWidget);
    expect(find.text('Science'), findsOneWidget);

    // Unfiled row
    expect(find.text('Unfiled'), findsOneWidget);

    // Favourites (1), Philosophy (1), and Unfiled items (1) all display '1 book'
    expect(find.text('1 book'), findsNWidgets(3));

    // Drain persistence timers
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Switching media segment updates item counts per kind', (tester) async {
    final f = Library.i.addFolder('My Mix', color: CollectionPalette.colors[0].toARGB32());
    Library.i.books.add(Book(id: 'b1', title: 'Book 1', format: BookFormat.epub, path: '', folderIds: [f.id]));
    AudioLibrary.i.books.add(Audiobook(id: 'a1', title: 'Audio 1', tracks: const [], folderIds: [f.id]));

    await tester.pumpWidget(buildApp(const FoldersScreen()));
    await tester.pumpAndSettle();

    // Under Books tab: 1 book
    expect(find.text('1 book'), findsOneWidget);

    // Tap Audio segment
    await tester.tap(find.text('Audio'));
    await tester.pumpAndSettle();

    // Under Audio tab: 1 audiobook
    expect(find.text('1 audiobook'), findsOneWidget);

    // Drain persistence timers
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Empty collections state shows message and new collection button', (tester) async {
    Library.i.folders.clear();

    await tester.pumpWidget(buildApp(const FoldersScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No collections yet'), findsOneWidget);
    expect(find.text('New collection'), findsWidgets);

    // Drain persistence timers
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Each segment shows its own empty state', (tester) async {
    Library.i.folders.clear();

    await tester.pumpWidget(buildApp(const FoldersScreen(kind: FolderKind.audio)));
    await tester.pumpAndSettle();
    expect(find.text('No collections yet'), findsOneWidget);

    await tester.tap(find.text('Podcasts'));
    await tester.pumpAndSettle();
    expect(find.text('No collections yet'), findsOneWidget);
    expect(find.text('Group your shows any way you like.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Long-press on a collection row offers edit and delete actions', (tester) async {
    Library.i.addFolder('Philosophy', color: CollectionPalette.colors[0].toARGB32());

    await tester.pumpWidget(buildApp(const FoldersScreen()));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Philosophy'));
    await tester.pumpAndSettle();

    expect(find.text('Edit name and colour'), findsOneWidget);
    expect(find.text('Delete collection'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Legacy radio folder kind loads gracefully without crashing UI', (tester) async {
    final legacyFolder = Folder.fromJson(const {'id': 'radio_fold', 'name': 'Old Stations', 'kind': 'radio', 'color': 0xFF5B8DFF});
    Library.i.folders.add(legacyFolder);

    await tester.pumpWidget(buildApp(const FoldersScreen(kind: FolderKind.books)));
    await tester.pumpAndSettle();

    expect(find.text('Collections'), findsOneWidget);
    expect(find.text('Old Stations'), findsOneWidget);

    // Drain persistence timers
    await tester.pump(const Duration(seconds: 1));
  });
}
