import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/screens/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      theme: buildTheme(Brightness.dark, Settings.i),
      home: child,
    );
  }

  void tallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('Settings screen', () {
    testWidgets('renders profile card and every group', (tester) async {
      tallView(tester);
      await tester.pumpWidget(wrap(const SettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Add your name'), findsOneWidget);
      expect(find.text('Daily goal 30 min'), findsOneWidget);

      for (final group in const [
        'Reading',
        'Listening',
        'Library',
        'Goals & widgets',
        'AI',
        'Data',
        'About',
      ]) {
        expect(find.text(group), findsOneWidget, reason: group);
      }

      for (final row in const [
        'Type',
        'Appearance',
        'Motion & gestures',
        'Progress on covers',
        'Read-aloud voices',
        'Playback',
        'New-episode alerts',
        'Downloads',
        'Library layout',
        'Auto-fetch metadata',
        'Collections',
        'Goals',
        'Home-screen widgets',
        'AI assistant & keys',
        'Backup & restore',
        'Storage used',
        'Version',
        'Licences',
      ]) {
        expect(find.text(row), findsOneWidget, reason: row);
      }
    });

    testWidgets('edits profile name and updates the row', (tester) async {
      tallView(tester);
      await tester.pumpWidget(wrap(const SettingsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add your name'));
      await tester.pumpAndSettle();
      expect(find.text('Profile'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Elena');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(Settings.i.userName, equals('Elena'));
      expect(find.text('Elena'), findsOneWidget);
    });

    testWidgets('restored toggles persist when tapped', (tester) async {
      tallView(tester);
      await tester.pumpWidget(wrap(const SettingsScreen()));
      await tester.pumpAndSettle();

      expect(Settings.i.showProgressOnCovers, isTrue);
      expect(Settings.i.autoFetchMetadata, isTrue);

      await tester.tap(find.text('Progress on covers'));
      await tester.pumpAndSettle();
      expect(Settings.i.showProgressOnCovers, isFalse);

      await tester.tap(find.text('Auto-fetch metadata'));
      await tester.pumpAndSettle();
      expect(Settings.i.autoFetchMetadata, isFalse);
    });

    testWidgets('opens the Motion & gestures page and its Advanced sub-page', (tester) async {
      tallView(tester);
      await tester.pumpWidget(wrap(const SettingsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Motion & gestures'));
      await tester.pumpAndSettle();
      expect(find.text('Tap zones'), findsOneWidget);
      expect(find.text('Advanced'), findsOneWidget);

      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      expect(find.text('Swipe sideways'), findsOneWidget);
      expect(find.text('Brightness edge'), findsOneWidget);
    });
  });
}
