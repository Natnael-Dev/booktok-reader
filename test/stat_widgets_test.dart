import 'dart:io';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/models/annotations.dart';
import 'package:booktok/screens/widgets_screen.dart';
import 'package:booktok/services/stat_widgets.dart';
import 'package:booktok/services/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Storage.data = Directory.systemTemp.createTempSync('widget_test');
    await Settings.i.load();
  });

  final now = DateTime(2026, 3, 10, 15);
  ReadingSession at(int daysAgo, int seconds, {String mode = 'scroll'}) => ReadingSession(bookId: 'b', start: DateTime(2026, 3, 10 - daysAgo, 9), seconds: seconds, mode: mode);

  test('today, the week and the total add up', () {
    final s = ScopeStats.compute([at(0, 600), at(0, 60), at(6, 100), at(7, 999)], now);
    expect(s.today, 660);
    expect(s.week, 760); // the 7-days-ago session is outside the week
    expect(s.total, 1759);
  });

  test('a streak survives until today is over', () {
    expect(ScopeStats.compute([at(1, 60), at(2, 60), at(3, 60)], now).streak, 3);
    expect(ScopeStats.compute([at(0, 60), at(1, 60)], now).streak, 2);
  });

  test('a gap, or under a minute, breaks the streak', () {
    expect(ScopeStats.compute([at(0, 60), at(2, 60)], now).streak, 1);
    expect(ScopeStats.compute([at(0, 59), at(1, 60)], now).streak, 1); // today doesn't count yet, yesterday does
    expect(ScopeStats.compute([at(5, 600)], now).streak, 0);
  });

  test('streaks run across a month boundary', () {
    final first = DateTime(2026, 3, 1, 15);
    final s = ScopeStats.compute([
      ReadingSession(bookId: 'b', start: DateTime(2026, 3, 1, 9), seconds: 60),
      ReadingSession(bookId: 'b', start: DateTime(2026, 2, 28, 9), seconds: 60),
    ], first);
    expect(s.streak, 2);
  });

  test('a widget style survives saving, and unset colours stay automatic', () {
    final st = WidgetStyle.fromJson(WidgetStyle(background: const Color(0xFFFFFFFF), accent: const Color(0xFF112233), font: 'Literata', opacity: .5, radius: 8, showWeek: false).toJson());
    expect(st.background, const Color(0xFFFFFFFF));
    expect(st.text, isNull);
    expect(st.accent, const Color(0xFF112233));
    expect(st.font, 'Literata');
    expect(st.opacity, .5);
    expect(st.showWeek, isFalse);
    expect(st.showGoal, isTrue);
    // Automatic text is dark on a light background and light on a dark one.
    expect(st.fg.computeLuminance(), lessThan(.2));
    expect(WidgetStyle().fg.computeLuminance(), greaterThan(.7));
  });

  test('historical radio sessions count towards listening and podcasts scope', () {
    final radioSession = at(0, 180, mode: 'radio');
    expect(radioSession.listening, isTrue);
    final stats = ScopeStats.compute([radioSession], now);
    expect(stats.today, 180);
    expect(stats.streak, 1);
  });

  test('modern presets provide dark, light, and blue presets with 28dp radius', () {
    final dark = WidgetStyle.preset('dark');
    expect(dark.radius, 28);
    expect(dark.background, const Color(0xFF141416));
    expect(dark.signal, const Color(0xFF2D6BFF));

    final light = WidgetStyle.preset('light');
    expect(light.radius, 28);
    expect(light.background, const Color(0xFFF2EFE8));
    expect(light.fg.computeLuminance(), lessThan(0.2));

    final blue = WidgetStyle.preset('blue');
    expect(blue.radius, 28);
    expect(blue.background, const Color(0xFF0D1B3E));
    expect(blue.signal, const Color(0xFF5B8DFF));
  });

  testWidgets('StatWidgetsScreen renders segmented controls and updates presets', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [Tokens()]),
        home: const StatWidgetsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Widgets'), findsOneWidget);
    expect(find.text('Add to home screen'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Blue'), findsOneWidget);

    // Tap Light preset
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(Settings.i.widgetPreset, equals('light'));

    // Tap Blue preset
    await tester.tap(find.text('Blue'));
    await tester.pumpAndSettle();
    expect(Settings.i.widgetPreset, equals('blue'));

    // Flush debounce schedule timer
    await tester.pump(const Duration(seconds: 2));
  });
}
