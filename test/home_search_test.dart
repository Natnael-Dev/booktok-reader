import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/widgets/home_search.dart';

void main() {
  testWidgets('HomeSearchField expands on tap and collapses on close', (tester) async {
    String query = '';
    bool expanded = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [Tokens()]),
        home: Scaffold(
          body: HomeSearchField(
            onQueryChanged: (q) => query = q,
            onExpandedChanged: (e) => expanded = e,
          ),
        ),
      ),
    );

    // Initial state: icon button is present
    expect(find.byType(TextField), findsNothing);
    expect(find.byTooltip('Search library'), findsOneWidget);

    // Tap to expand
    await tester.tap(find.byTooltip('Search library'));
    await tester.pumpAndSettle();

    expect(expanded, isTrue);
    expect(find.byType(TextField), findsOneWidget);

    // Enter text
    await tester.enterText(find.byType(TextField), 'Dracula');
    expect(query, equals('Dracula'));

    // Tap close button by key to collapse
    await tester.tap(find.byKey(const Key('home_search_close_button')));
    await tester.pumpAndSettle();

    expect(expanded, isFalse);
    expect(query, equals(''));
  });

  testWidgets('HomeSearchResultsOverlay renders empty state when no matches', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [Tokens()]),
        home: Scaffold(
          body: HomeSearchResultsOverlay(
            query: 'nonexistenttitlexyz123',
            onSelectBook: (_) {},
            onSelectAudiobook: (_) {},
            onDismiss: () {},
          ),
        ),
      ),
    );

    expect(find.text('No matching books or audiobooks'), findsOneWidget);
    expect(find.text('Search online for "nonexistenttitlexyz123"'), findsOneWidget);
  });
}
