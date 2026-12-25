import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/screens/player_screen.dart';
import 'package:booktok/screens/player_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
  });

  group('Player Widgets Tests', () {
    testWidgets('PlayerSkipButton renders rotation icon, numeral label, and triggers callback', (tester) async {
      bool backTapped = false;
      bool forwardTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: Scaffold(
            body: Row(
              children: [
                PlayerSkipButton(
                  seconds: -10,
                  onPressed: () => backTapped = true,
                ),
                PlayerSkipButton(
                  seconds: 30,
                  onPressed: () => forwardTapped = true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('10'), findsOneWidget);
      expect(find.text('30'), findsOneWidget);
      expect(find.byIcon(LucideIcons.rotateCcw), findsOneWidget);
      expect(find.byIcon(LucideIcons.rotateCw), findsOneWidget);

      await tester.tap(find.text('10'));
      expect(backTapped, isTrue);

      await tester.tap(find.text('30'));
      expect(forwardTapped, isTrue);
    });

    testWidgets('PlayerDualProgress renders scrub slider and clock labels', (tester) async {
      Duration? seeked;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: Scaffold(
            body: PlayerDualProgress(
              position: const Duration(minutes: 5, seconds: 30),
              duration: const Duration(minutes: 20),
              onSeek: (d) => seeked = d,
              bookProgress: 0.45,
              totalRemaining: const Duration(hours: 3, minutes: 15),
            ),
          ),
        ),
      );

      expect(seeked, isNull);
      expect(find.text('5:30'), findsOneWidget);
      expect(find.text('-14:30'), findsOneWidget);
      expect(find.text('45% total'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
    });

    testWidgets('PlayerSpeedSheet allows selecting speed preset', (tester) async {
      double selectedSpeed = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: Scaffold(
            body: PlayerSpeedSheet(
              currentSpeed: 1.0,
              onSpeedChanged: (s) => selectedSpeed = s,
            ),
          ),
        ),
      );

      expect(find.text('Playback speed'), findsOneWidget);
      expect(find.text('1.50×'), findsOneWidget);

      await tester.tap(find.text('1.50×'));
      await tester.pumpAndSettle();
      expect(selectedSpeed, 1.5);
    });

    testWidgets('PlayerSleepSheet renders durations and triggers selection', (tester) async {
      int? selectedMinutes;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: Scaffold(
            body: PlayerSleepSheet(
              activeMinutes: null,
              atTrackEnd: false,
              onSelectDuration: (m) => selectedMinutes = m,
              onSelectTrackEnd: () {},
              onCancel: () {},
            ),
          ),
        ),
      );

      expect(find.text('Sleep timer'), findsOneWidget);
      expect(find.text('15m'), findsOneWidget);
      expect(find.text('30m'), findsOneWidget);
      expect(find.text('End of chapter'), findsOneWidget);

      await tester.tap(find.text('30m'));
      expect(selectedMinutes, 30);
    });

    testWidgets('PlayerScreen renders empty state when nothing playing', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: const PlayerScreen(),
        ),
      );

      expect(find.text('Nothing playing'), findsOneWidget);
    });
  });
}
