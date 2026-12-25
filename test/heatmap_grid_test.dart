import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/services/activity_stats.dart';
import 'package:booktok/widgets/heatmap_grid.dart';

void main() {
  testWidgets('HeatmapGrid renders 84 cells in 12 weeks Sunday-first', (tester) async {
    final now = DateTime(2026, 11, 7); // Saturday
    final stats = ActivityStats.compute([], now: now);
    final contributions = stats.compute12Weeks(now);

    expect(contributions.length, equals(84));
    expect(contributions.first.date.weekday, equals(DateTime.sunday));

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [Tokens()]),
        home: Scaffold(
          body: HeatmapGrid(contributions: contributions),
        ),
      ),
    );

    expect(find.text('Reading activity'), findsOneWidget);
    expect(find.text('Less'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    expect(find.text('S'), findsNWidgets(2)); // Sunday & Saturday
    expect(find.text('M'), findsOneWidget);
  });

  testWidgets('HeatmapGrid tapping cell toggles interactive tooltip', (tester) async {
    final contributions = List.generate(84, (i) {
      final d = DateTime(2026, 8, 16).add(Duration(days: i));
      return DailyContribution(
        date: d,
        seconds: i == 83 ? 1800 : 0, // 30 mins on last day
        level: i == 83 ? 3 : 0,
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [Tokens()]),
        home: Scaffold(
          body: HeatmapGrid(contributions: contributions),
        ),
      ),
    );

    // No tooltip before tap
    expect(find.text('30 min read'), findsNothing);

    // Tap the last cell
    final gestureDetectors = find.byType(GestureDetector);
    await tester.tap(gestureDetectors.last);
    await tester.pumpAndSettle();

    // Tooltip is visible
    expect(find.text('30 min read'), findsOneWidget);

    // Tap again to dismiss
    await tester.tap(gestureDetectors.last);
    await tester.pumpAndSettle();

    expect(find.text('30 min read'), findsNothing);
  });
}
