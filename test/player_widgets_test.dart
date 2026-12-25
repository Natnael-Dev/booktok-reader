import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/screens/player_widgets.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      theme: buildTheme(Brightness.dark, Settings.i),
      home: Scaffold(body: child),
    );
  }

  group('Player Widgets Unit & Widget Tests', () {
    test('DominantColorService manages memory cache', () {
      DominantColorService.clear();
      const fallback = Color(0xFF2D6BFF);
      expect(DominantColorService.getCached('test_key', fallback), equals(fallback));

      const newColor = Color(0xFF10B981);
      DominantColorService.setCached('test_key', newColor);
      expect(DominantColorService.getCached('test_key', fallback), equals(newColor));

      DominantColorService.clear();
      expect(DominantColorService.getCached('test_key', fallback), equals(fallback));
    });

    testWidgets('PlayerSkipButton renders -10 and triggers callback', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        wrap(
          PlayerSkipButton(
            seconds: -10,
            onPressed: () => tapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('10'), findsOneWidget);
      expect(find.byIcon(LucideIcons.rotateCcw), findsOneWidget);

      await tester.tap(find.byType(PlayerSkipButton));
      expect(tapped, isTrue);
    });

    testWidgets('PlayerSkipButton renders +30 and triggers callback', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        wrap(
          PlayerSkipButton(
            seconds: 30,
            onPressed: () => tapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('30'), findsOneWidget);
      expect(find.byIcon(LucideIcons.rotateCw), findsOneWidget);

      await tester.tap(find.byType(PlayerSkipButton));
      expect(tapped, isTrue);
    });

    testWidgets('PlayerDualProgress renders chapter clocks and book progress', (tester) async {
      Duration? sought;
      await tester.pumpWidget(
        wrap(
          PlayerDualProgress(
            position: const Duration(minutes: 2, seconds: 15),
            duration: const Duration(minutes: 10),
            onSeek: (d) => sought = d,
            bookProgress: 0.45,
            totalRemaining: const Duration(hours: 1, minutes: 20),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2:15'), findsOneWidget);
      expect(find.text('-7:45'), findsOneWidget);
      expect(find.text('45% total'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      await tester.tap(find.byType(Slider));
      expect(sought, isNotNull);
    });

    testWidgets('PlayerSpeedSheet displays presets and calls callback', (tester) async {
      double selectedSpeed = 1.0;
      await tester.pumpWidget(
        wrap(
          PlayerSpeedSheet(
            currentSpeed: 1.0,
            onSpeedChanged: (s) => selectedSpeed = s,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Playback speed'), findsOneWidget);
      expect(find.text('1.25×'), findsOneWidget);

      await tester.tap(find.text('1.25×'));
      await tester.pump();
      expect(selectedSpeed, equals(1.25));
    });

    testWidgets('PlayerSleepSheet displays duration chips and calls callback', (tester) async {
      int? minutes;
      bool endOfChapter = false;
      await tester.pumpWidget(
        wrap(
          PlayerSleepSheet(
            activeMinutes: null,
            atTrackEnd: false,
            onSelectDuration: (m) => minutes = m,
            onSelectTrackEnd: () => endOfChapter = true,
            onCancel: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sleep timer'), findsOneWidget);
      expect(find.text('15m'), findsOneWidget);
      expect(find.text('End of chapter'), findsOneWidget);

      await tester.tap(find.text('15m'));
      expect(minutes, equals(15));

      await tester.tap(find.text('End of chapter'));
      expect(endOfChapter, isTrue);
    });
  });
}
