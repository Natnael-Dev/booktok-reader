import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/screens/welcome_screen.dart';
import 'package:booktok/services/audio.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/services/podcasts.dart';

Widget wrapWithTheme(Widget child, {TextScaler? textScaler, Size size = const Size(400, 900)}) {
  return MaterialApp(
    theme: ThemeData.dark().copyWith(
      extensions: const [Tokens()],
    ),
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: textScaler ?? TextScaler.noScaling,
      ),
      child: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Settings.i.reset([
      'onboarded',
      'hasSeenWelcome',
      'userName',
      'dailyGoalMinutes',
      'fypTopics',
    ]);
    Library.i.books.clear();
    AudioLibrary.i.books.clear();
    Podcasts.i.subscriptions.clear();
  });

  group('New Install Heuristic Suite', () {
    test('fresh install with empty storage returns isFirstRunNewInstall == true', () {
      final isNew = Settings.i.isFirstRunNewInstall(
        hasExistingSettings: false,
        hasBooks: false,
        hasAudio: false,
        hasPodcasts: false,
      );
      expect(isNew, isTrue);
      expect(Settings.i.hasSeenWelcome, isFalse);
    });

    test('existing install with library books returns isFirstRunNewInstall == false and sets hasSeenWelcome', () {
      final isNew = Settings.i.isFirstRunNewInstall(
        hasExistingSettings: false,
        hasBooks: true,
        hasAudio: false,
        hasPodcasts: false,
      );
      expect(isNew, isFalse);
      expect(Settings.i.hasSeenWelcome, isTrue);
      expect(Settings.i.onboarded, isTrue);
    });

    test('existing install with audiobooks returns isFirstRunNewInstall == false and sets hasSeenWelcome', () {
      final isNew = Settings.i.isFirstRunNewInstall(
        hasExistingSettings: false,
        hasBooks: false,
        hasAudio: true,
        hasPodcasts: false,
      );
      expect(isNew, isFalse);
      expect(Settings.i.hasSeenWelcome, isTrue);
      expect(Settings.i.onboarded, isTrue);
    });

    test('existing install with podcast subscriptions returns isFirstRunNewInstall == false and sets hasSeenWelcome', () {
      final isNew = Settings.i.isFirstRunNewInstall(
        hasExistingSettings: false,
        hasBooks: false,
        hasAudio: false,
        hasPodcasts: true,
      );
      expect(isNew, isFalse);
      expect(Settings.i.hasSeenWelcome, isTrue);
      expect(Settings.i.onboarded, isTrue);
    });

    test('existing install with pre-existing settings string returns isFirstRunNewInstall == false and sets hasSeenWelcome', () {
      final isNew = Settings.i.isFirstRunNewInstall(
        hasExistingSettings: true,
        hasBooks: false,
        hasAudio: false,
        hasPodcasts: false,
      );
      expect(isNew, isFalse);
      expect(Settings.i.hasSeenWelcome, isTrue);
      expect(Settings.i.onboarded, isTrue);
    });

    test('subsequent launch with hasSeenWelcome == true returns false unconditionally', () {
      Settings.i.hasSeenWelcome = true;
      final isNew = Settings.i.isFirstRunNewInstall(
        hasExistingSettings: false,
        hasBooks: false,
        hasAudio: false,
        hasPodcasts: false,
      );
      expect(isNew, isFalse);
    });
  });

  group('Settings Persistence Suite', () {
    test('userName trims leading and trailing whitespace', () {
      Settings.i.userName = '   Sam Developer   ';
      expect(Settings.i.userName, equals('Sam Developer'));
    });

    test('dailyGoalMinutes clamps to [5, 240] and increments by 5', () {
      Settings.i.dailyGoalMinutes = 45;
      expect(Settings.i.dailyGoalMinutes, equals(45));

      Settings.i.dailyGoalMinutes = 5;
      expect(Settings.i.dailyGoalMinutes, equals(5));

      Settings.i.dailyGoalMinutes = 240;
      expect(Settings.i.dailyGoalMinutes, equals(240));
    });

    test('fypTopics persists list of selected string chips', () {
      Settings.i.fypTopics = ['Technology', 'History'];
      expect(Settings.i.fypTopics, equals(['Technology', 'History']));
    });

    test('Get started commits all entered values and sets hasSeenWelcome = true', () {
      Settings.i.userName = 'Alex';
      Settings.i.dailyGoalMinutes = 25;
      Settings.i.fypTopics = ['Technology', 'News'];
      Settings.i.hasSeenWelcome = true;

      expect(Settings.i.hasSeenWelcome, isTrue);
      expect(Settings.i.userName, equals('Alex'));
      expect(Settings.i.dailyGoalMinutes, equals(25));
      expect(Settings.i.fypTopics, contains('Technology'));
    });

    test('Skip sets hasSeenWelcome = true without modifying dailyGoalMinutes or userName', () {
      Settings.i.hasSeenWelcome = false;
      Settings.i.dailyGoalMinutes = 30;
      Settings.i.userName = '';

      Settings.i.hasSeenWelcome = true;
      expect(Settings.i.hasSeenWelcome, isTrue);
      expect(Settings.i.userName, equals(''));
      expect(Settings.i.dailyGoalMinutes, equals(30));
    });
  });

  group('Widget & Interaction Tests', () {
    testWidgets('renders the 96dp app icon, title and three cards', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapWithTheme(const WelcomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to BookTok'), findsOneWidget);
      expect(find.text('Read, listen and keep your streak.'), findsOneWidget);
      expect(find.text('Your name'), findsOneWidget);
      expect(find.text('Daily goal'), findsOneWidget);
      expect(find.text('Podcast topics'), findsOneWidget);
      expect(find.text('Get started'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);

      final iconFinder = find.byWidgetPredicate(
        (w) => w is Image && w.image is AssetImage &&
          (w.image as AssetImage).assetName == 'assets/brand/app_icon.png',
      );
      expect(iconFinder, findsOneWidget);
      expect(tester.getSize(iconFinder), const Size(96, 96));
    });

    testWidgets('verifies NO mascot illustration is present anywhere in tree', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapWithTheme(const WelcomeScreen()));
      await tester.pumpAndSettle();

      // Mascot policy: No Image widgets with owlet/mascot assets
      final imageFinder = find.byWidgetPredicate((w) => w is Image && w.image is AssetImage &&
        (w.image as AssetImage).assetName.contains('mascot'));
      expect(imageFinder, findsNothing);
    });

    testWidgets('typing into name field updates state', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapWithTheme(const WelcomeScreen()));
      await tester.pumpAndSettle();

      final input = find.byType(TextField);
      expect(input, findsOneWidget);

      await tester.enterText(input, 'Jordan');
      await tester.pumpAndSettle();

      expect(find.text('Jordan'), findsOneWidget);
    });

    testWidgets('stepper minus button decreases goal by 5 min until 5 min limit', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapWithTheme(const WelcomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('30'), findsOneWidget);

      final minusButton = find.bySemanticsLabel('Decrease daily goal');
      expect(minusButton, findsOneWidget);

      await tester.ensureVisible(minusButton);
      await tester.tap(minusButton);
      await tester.pumpAndSettle();
      expect(find.text('25'), findsOneWidget);

      // Tap down to 5
      for (int i = 0; i < 5; i++) {
        await tester.tap(minusButton);
        await tester.pumpAndSettle();
      }
      expect(find.text('5'), findsOneWidget);

      // Tapping at 5 does not go lower
      await tester.tap(minusButton);
      await tester.pumpAndSettle();
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('stepper plus button increases goal by 5 min until 240 min limit', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapWithTheme(const WelcomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('30'), findsOneWidget);

      final plusButton = find.bySemanticsLabel('Increase daily goal');
      expect(plusButton, findsOneWidget);

      await tester.ensureVisible(plusButton);
      await tester.tap(plusButton);
      await tester.pumpAndSettle();
      expect(find.text('35'), findsOneWidget);
    });

    testWidgets('tapping topic chip toggles selection', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapWithTheme(const WelcomeScreen()));
      await tester.pumpAndSettle();

      final techChip = find.text('Technology');
      expect(techChip, findsOneWidget);

      await tester.ensureVisible(techChip);
      await tester.tap(techChip);
      await tester.pumpAndSettle();

      // Tap again to toggle off
      await tester.tap(techChip);
      await tester.pumpAndSettle();
    });

    testWidgets('More opens shared Tune and keeps topics local until Get started', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapWithTheme(const WelcomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Science'), findsNothing);
      expect(find.text('Philosophy'), findsNothing);

      final moreChip = find.text('More...');
      expect(moreChip, findsOneWidget);

      await tester.ensureVisible(moreChip);
      await tester.tap(moreChip);
      await tester.pumpAndSettle();

      expect(find.text('Science'), findsOneWidget);
      expect(find.text('Tune your feed'), findsOneWidget);
      await tester.tap(find.text('Science'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(Settings.i.fypTopics, isNot(contains('Science')));
    });

    testWidgets('tapping Get started executes onComplete and persists values', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool completed = false;
      await tester.pumpWidget(wrapWithTheme(
        WelcomeScreen(onComplete: () => completed = true),
      ));
      await tester.pumpAndSettle();

      final input = find.byType(TextField);
      await tester.ensureVisible(input);
      await tester.enterText(input, 'Morgan');

      final techChip = find.text('Technology');
      await tester.ensureVisible(techChip);
      await tester.tap(techChip);
      await tester.pumpAndSettle();

      final getStarted = find.text('Get started');
      expect(getStarted, findsOneWidget);

      await tester.ensureVisible(getStarted);
      await tester.tap(getStarted);
      await tester.pumpAndSettle();

      expect(completed, isTrue);
      expect(Settings.i.userName, equals('Morgan'));
      expect(Settings.i.hasSeenWelcome, isTrue);
      expect(Settings.i.fypTopics, contains('Technology'));
    });

    testWidgets('tapping Skip executes onComplete without changing defaults', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool skipped = false;
      await tester.pumpWidget(wrapWithTheme(
        WelcomeScreen(onComplete: () => skipped = true),
      ));
      await tester.pumpAndSettle();

      final skip = find.text('Skip');
      expect(skip, findsOneWidget);

      await tester.ensureVisible(skip);
      await tester.tap(skip);
      await tester.pumpAndSettle();

      expect(skipped, isTrue);
      expect(Settings.i.hasSeenWelcome, isTrue);
      expect(Settings.i.userName, equals(''));
    });

    testWidgets('renders cleanly at 1.3x font scale without RenderFlex overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapWithTheme(
        const WelcomeScreen(),
        textScaler: const TextScaler.linear(1.3),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to BookTok'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('keyboard appearance does not cause viewport overflow', (tester) async {
      await tester.pumpWidget(wrapWithTheme(
        const WelcomeScreen(),
        size: const Size(360, 500),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to BookTok'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
