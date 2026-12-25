import 'package:booktok/core/glass.dart';
import 'package:booktok/core/icons.dart';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/core/type.dart';
import 'package:booktok/core/ui.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/screens/discover_screen.dart';
import 'package:booktok/screens/home_screen.dart';
import 'package:booktok/screens/shell.dart';
import 'package:booktok/services/audio.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/widgets/home_search.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (_) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (_) async => null,
    );
  });

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Settings.i.zen = true;
    shellTab.value = 0;
  });

  tearDown(() {
    shellTab.value = 0;
  });

  Widget wrap(
    Widget child, {
    ThemeData? theme,
    MediaQueryData? mediaQuery,
    bool center = true,
  }) {
    Widget body = center ? Center(child: child) : child;
    Widget app = MaterialApp(
      theme: theme ?? buildTheme(Brightness.dark, Settings.i),
      home: Scaffold(body: body),
    );
    if (mediaQuery != null) {
      app = MediaQuery(data: mediaQuery, child: app);
    }
    return app;
  }

  group('Tokens & Typography Foundation', () {
    test('Tokens surface, raised, thumb, accentPressed, and settingsTile palette match contract', () {
      final theme = buildTheme(Brightness.dark, Settings.i);
      final t = theme.extension<Tokens>()!;

      expect(t.bg, equals(const Color(0xFF000000)));
      expect(t.surface, equals(const Color(0xFF121212)));
      expect(t.raised, equals(const Color(0xFF1C1C1E)));
      expect(t.thumb, equals(const Color(0xFF3A3A3C)));
      expect(t.accent, equals(const Color(0xFF2D6BFF)));
      expect(t.accentPressed, equals(const Color(0xFF2459D6)));
      expect(t.accentText, equals(const Color(0xFF5B8DFF)));

      expect(t.settingsTileBlue, equals(const Color(0xFF2D6BFF)));
      expect(t.settingsTileOrange, equals(const Color(0xFFFF9F0A)));
      expect(t.settingsTileRed, equals(const Color(0xFFFF453A)));
      expect(t.settingsTileGreen, equals(const Color(0xFF30D158)));
      expect(t.settingsTileIndigo, equals(const Color(0xFF5E5CE6)));
      expect(t.settingsTileTeal, equals(const Color(0xFF40C8E0)));
      expect(t.settingsTileGrey, equals(const Color(0xFF8E8E93)));
    });

    test('AppType scale matches the design tokens (display 34/w800, title2 22/w700, subhead 13, footnote 12)', () {
      final origFetching = GoogleFonts.config.allowRuntimeFetching;
      GoogleFonts.config.allowRuntimeFetching = false;
      addTearDown(() => GoogleFonts.config.allowRuntimeFetching = origFetching);

      final display = AppType.display();
      expect(display.fontFamily, contains('Inter'));
      expect(display.fontSize, equals(34.0));
      expect(display.height, closeTo(40 / 34, 0.001));
      expect(display.fontWeight, equals(FontWeight.w800));
      expect(display.letterSpacing, equals(-0.4));

      final title1 = AppType.title1();
      expect(title1.fontSize, equals(28.0));
      expect(title1.fontWeight, equals(FontWeight.w700));

      final title2 = AppType.title2();
      expect(title2.fontSize, equals(22.0));
      expect(title2.height, closeTo(28 / 22, 0.001));
      expect(title2.fontWeight, equals(FontWeight.w700));

      final headline = AppType.headline();
      expect(headline.fontSize, equals(17.0));
      expect(headline.fontWeight, equals(FontWeight.w600));

      final body = AppType.body();
      expect(body.fontSize, equals(16.0));
      expect(body.fontWeight, equals(FontWeight.w400));

      final callout = AppType.callout();
      expect(callout.fontSize, equals(15.0));
      expect(callout.fontWeight, equals(FontWeight.w400));

      final subhead = AppType.subhead();
      expect(subhead.fontSize, equals(13.0));
      expect(subhead.height, closeTo(18 / 13, 0.001));
      expect(subhead.fontWeight, equals(FontWeight.w500));

      final footnote = AppType.footnote();
      expect(footnote.fontSize, equals(12.0));
      expect(footnote.height, closeTo(16 / 12, 0.001));
      expect(footnote.fontWeight, equals(FontWeight.w400));

      final caption = AppType.caption();
      expect(caption.fontSize, equals(12.0));
      expect(caption.fontWeight, equals(FontWeight.w500));

      final navLabel = AppType.navLabel();
      expect(navLabel.fontSize, equals(11.0));
      expect(navLabel.fontWeight, equals(FontWeight.w500));
    });
  });

  group('Surfaces & Cards (No Outlines)', () {
    testWidgets('GlassCard has no border outline and uses surface fill', (tester) async {
      await tester.pumpWidget(wrap(
        const GlassCard(child: Text('Card Content')),
      ));

      final container = tester.widget<Container>(find.byType(Container).first);
      final decoration = container.decoration as BoxDecoration;

      expect(decoration.border, isNull, reason: 'GlassCard must not have a border outline');
      expect(decoration.color, equals(const Color(0xFF121212)));
      expect(decoration.borderRadius, equals(BorderRadius.circular(20.0)));
    });

    testWidgets('Panel has no border outline and uses surface fill', (tester) async {
      await tester.pumpWidget(wrap(
        const Panel(child: Text('Panel Content')),
      ));

      final container = tester.widget<Container>(find.byType(Container).first);
      final decoration = container.decoration as BoxDecoration;

      expect(decoration.border, isNull, reason: 'Panel must not have a border outline');
      expect(decoration.color, equals(const Color(0xFF121212)));
    });
  });

  group('Buttons, Variants, Press/Disabled States & Semantics', () {
    testWidgets('PrimaryButton default, ghost (borderless), pressed scale/fill, and disabled opacity', (tester) async {
      var tapped = false;
      await tester.pumpWidget(wrap(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton('Confirm', icon: AppIcons.sparkles, onTap: () => tapped = true),
            const SizedBox(height: 12),
            PrimaryButton('Ghost Action', ghost: true, onTap: () {}),
            const SizedBox(height: 12),
            const PrimaryButton('Disabled Action', onTap: null),
          ],
        ),
      ));

      // 1. Default PrimaryButton: 50dp pill, #2D6BFF, no border, 20dp leading icon
      final primaryFinder = find.widgetWithText(PrimaryButton, 'Confirm');
      final primaryContainer = tester.widget<Container>(
        find.descendant(of: primaryFinder, matching: find.byType(Container)),
      );
      final primaryDec = primaryContainer.decoration as BoxDecoration;
      expect(primaryDec.border, isNull, reason: 'PrimaryButton must not have an outline');
      expect(primaryDec.color, equals(const Color(0xFF2D6BFF)));
      expect(tester.getSize(primaryFinder).height, equals(50.0));
      final primaryIcon = tester.widget<Icon>(
        find.descendant(of: primaryFinder, matching: find.byIcon(AppIcons.sparkles)),
      );
      expect(primaryIcon.size, equals(20.0));

      // Pointer-down pressed state: scale 0.97 + accentPressed (#2459D6)
      final gesture = await tester.startGesture(tester.getCenter(primaryFinder));
      await tester.pump();
      final pressedScale = tester.widget<AnimatedScale>(
        find.descendant(of: primaryFinder, matching: find.byType(AnimatedScale)),
      );
      expect(pressedScale.scale, equals(0.97));
      final pressedContainer = tester.widget<Container>(
        find.descendant(of: primaryFinder, matching: find.byType(Container)),
      );
      expect((pressedContainer.decoration as BoxDecoration).color, equals(const Color(0xFF2459D6)));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tapped, isTrue);

      // 2. Ghost PrimaryButton: NO border outline, raised fill (#1C1C1E), darkens to thumb (#3A3A3C) on press
      final ghostFinder = find.widgetWithText(PrimaryButton, 'Ghost Action');
      final ghostContainer = tester.widget<Container>(
        find.descendant(of: ghostFinder, matching: find.byType(Container)),
      );
      final ghostDec = ghostContainer.decoration as BoxDecoration;
      expect(ghostDec.border, isNull, reason: 'Ghost PrimaryButton must not have a border outline in zen mode');
      expect(ghostDec.color, equals(const Color(0xFF1C1C1E)));

      final ghostGesture = await tester.startGesture(tester.getCenter(ghostFinder));
      await tester.pump();
      final ghostPressedContainer = tester.widget<Container>(
        find.descendant(of: ghostFinder, matching: find.byType(Container)),
      );
      expect((ghostPressedContainer.decoration as BoxDecoration).color, equals(const Color(0xFF3A3A3C)));
      await ghostGesture.up();
      await tester.pumpAndSettle();

      // 3. Disabled PrimaryButton: 0.4 opacity
      final disabledFinder = find.widgetWithText(PrimaryButton, 'Disabled Action');
      final disabledOpacity = tester.widget<Opacity>(
        find.descendant(of: disabledFinder, matching: find.byType(Opacity)),
      );
      expect(disabledOpacity.opacity, equals(0.4));
    });

    testWidgets('SecondaryButton renders raised fill without outline, press scale/fill, and disabled 0.4', (tester) async {
      await tester.pumpWidget(wrap(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SecondaryButton(label: 'Cancel', onPressed: () {}),
            const SizedBox(height: 12),
            const SecondaryButton(label: 'Disabled', onPressed: null),
          ],
        ),
      ));

      final btnFinder = find.widgetWithText(SecondaryButton, 'Cancel');
      final container = tester.widget<Container>(
        find.descendant(of: btnFinder, matching: find.byType(Container)),
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.border, isNull);
      expect(decoration.color, equals(const Color(0xFF1C1C1E)));

      final gesture = await tester.startGesture(tester.getCenter(btnFinder));
      await tester.pump();
      final scale = tester.widget<AnimatedScale>(
        find.descendant(of: btnFinder, matching: find.byType(AnimatedScale)),
      );
      expect(scale.scale, equals(0.97));
      final pressed = tester.widget<Container>(
        find.descendant(of: btnFinder, matching: find.byType(Container)),
      );
      expect((pressed.decoration as BoxDecoration).color, equals(const Color(0xFF3A3A3C)));
      await gesture.up();
      await tester.pumpAndSettle();

      final disabledFinder = find.widgetWithText(SecondaryButton, 'Disabled');
      final opacity = tester.widget<Opacity>(
        find.descendant(of: disabledFinder, matching: find.byType(Opacity)),
      );
      expect(opacity.opacity, equals(0.4));
    });

    testWidgets('IconCircleButton, PlayButton, ToolButton, TextButtonX enforce 44dp targets and semantics', (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(wrap(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconCircleButton(icon: AppIcons.search, tooltip: 'Search library', size: 32, onPressed: () {}),
              IconCircleButton(icon: AppIcons.back, tooltip: 'Back', circle: true, onPressed: () {}),
              PlayButton(playing: false, onPressed: () {}),
              ToolButton(AppIcons.plus, size: 40, tooltip: 'Add item', onTap: () {}),
              const TextButtonX(label: 'Disabled text', onPressed: null),
            ],
          ),
        ));

        // Bare default IconCircleButton: >= 44dp, no circle decoration, Semantics label
        final bareIconBtn = find.byType(IconCircleButton).first;
        expect(tester.getSize(bareIconBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(bareIconBtn).height, greaterThanOrEqualTo(44.0));
        final bareContainer = tester.widget<Container>(
          find.descendant(of: bareIconBtn, matching: find.byType(Container)),
        );
        expect(bareContainer.decoration, isNull);
        expect(find.bySemanticsLabel('Search library'), findsOneWidget);

        // Circle IconCircleButton: circular, borderless
        final circleIconBtn = find.byType(IconCircleButton).last;
        final circleContainer = tester.widget<Container>(
          find.descendant(of: circleIconBtn, matching: find.byType(Container)),
        );
        final circleDec = circleContainer.decoration as BoxDecoration;
        expect(circleDec.shape, equals(BoxShape.circle));
        expect(circleDec.border, isNull);

        // PlayButton: circular shape + 'Play' semantic label
        final playFinder = find.byType(PlayButton);
        final playContainer = tester.widget<Container>(
          find.descendant(of: playFinder, matching: find.byType(Container)),
        );
        expect((playContainer.decoration as BoxDecoration).shape, equals(BoxShape.circle));
        expect(find.bySemanticsLabel('Play'), findsOneWidget);

        // ToolButton: clamped to >= 44dp even when size=40 requested
        final toolFinder = find.byType(ToolButton);
        expect(tester.getSize(toolFinder).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(toolFinder).height, greaterThanOrEqualTo(44.0));
        expect(find.bySemanticsLabel('Add item'), findsOneWidget);

        // TextButtonX disabled opacity == 0.4
        final textBtnFinder = find.byType(TextButtonX);
        final textBtnOpacity = tester.widget<Opacity>(
          find.descendant(of: textBtnFinder, matching: find.byType(Opacity)),
        );
        expect(textBtnOpacity.opacity, equals(0.4));
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets('ToolButton implements 0.97 press scale, pressed fill, release/cancel, onLongPress, disabled, and reduced motion', (tester) async {
      var tapCount = 0;
      var longPressCount = 0;

      await tester.pumpWidget(wrap(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ToolButton(
              AppIcons.plus,
              tooltip: 'Add item',
              onTap: () => tapCount++,
              onLongPress: () => longPressCount++,
            ),
            const SizedBox(width: 12),
            ToolButton(
              AppIcons.check,
              tooltip: 'Active tool',
              active: true,
              onTap: () {},
            ),
            const SizedBox(width: 12),
            const ToolButton(
              AppIcons.close,
              tooltip: 'Disabled tool',
              onTap: null,
            ),
          ],
        ),
      ));

      final inactiveBtn = find.byType(ToolButton).at(0);
      final activeBtn = find.byType(ToolButton).at(1);
      final disabledBtn = find.byType(ToolButton).at(2);

      // 1. Pointer down on inactive ToolButton: scale 0.97 + fill thumb (#3A3A3C)
      final downGesture = await tester.startGesture(tester.getCenter(inactiveBtn));
      await tester.pump();
      expect(
        tester.widget<AnimatedScale>(find.descendant(of: inactiveBtn, matching: find.byType(AnimatedScale))).scale,
        equals(0.97),
      );
      expect(
        (tester.widget<AnimatedContainer>(find.descendant(of: inactiveBtn, matching: find.byType(AnimatedContainer))).decoration as BoxDecoration).color,
        equals(const Color(0xFF3A3A3C)),
      );

      // Release -> scale returns to 1.0, fill returns to raised (#1C1C1E), onTap fires
      await downGesture.up();
      await tester.pumpAndSettle();
      expect(tapCount, equals(1));
      expect(
        tester.widget<AnimatedScale>(find.descendant(of: inactiveBtn, matching: find.byType(AnimatedScale))).scale,
        equals(1.0),
      );
      expect(
        (tester.widget<AnimatedContainer>(find.descendant(of: inactiveBtn, matching: find.byType(AnimatedContainer))).decoration as BoxDecoration).color,
        equals(const Color(0xFF1C1C1E)),
      );

      // 2. Pointer cancel -> scale resets to 1.0 without firing onTap
      final cancelGesture = await tester.startGesture(tester.getCenter(inactiveBtn));
      await tester.pump();
      expect(
        tester.widget<AnimatedScale>(find.descendant(of: inactiveBtn, matching: find.byType(AnimatedScale))).scale,
        equals(0.97),
      );
      await cancelGesture.cancel();
      await tester.pumpAndSettle();
      expect(tapCount, equals(1));
      expect(
        tester.widget<AnimatedScale>(find.descendant(of: inactiveBtn, matching: find.byType(AnimatedScale))).scale,
        equals(1.0),
      );

      // 3. Long press still fires
      await tester.longPress(inactiveBtn);
      await tester.pumpAndSettle();
      expect(longPressCount, equals(1));

      // 4. Active ToolButton pointer down -> fill darkens to accentPressed (#2459D6)
      final activeGesture = await tester.startGesture(tester.getCenter(activeBtn));
      await tester.pump();
      expect(
        (tester.widget<AnimatedContainer>(find.descendant(of: activeBtn, matching: find.byType(AnimatedContainer))).decoration as BoxDecoration).color,
        equals(const Color(0xFF2459D6)),
      );
      await activeGesture.up();
      await tester.pumpAndSettle();

      // 5. Disabled ToolButton -> opacity 0.4 and no press scaling
      expect(
        tester.widget<Opacity>(find.descendant(of: disabledBtn, matching: find.byType(Opacity))).opacity,
        equals(0.4),
      );
      final disabledGesture = await tester.startGesture(tester.getCenter(disabledBtn));
      await tester.pump();
      expect(
        tester.widget<AnimatedScale>(find.descendant(of: disabledBtn, matching: find.byType(AnimatedScale))).scale,
        equals(1.0),
      );
      await disabledGesture.up();

      // 6. Reduced motion -> AnimatedScale duration is Duration.zero
      await tester.pumpWidget(wrap(
        ToolButton(AppIcons.plus, tooltip: 'Reduced motion tool', onTap: () {}),
        mediaQuery: const MediaQueryData(disableAnimations: true),
      ));
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).duration,
        equals(Duration.zero),
      );
    });

    testWidgets('SettingSlider steppers expose distinct meaningful semantics and disabled min/max boundaries', (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        int current = 12;
        await tester.pumpWidget(wrap(
          StatefulBuilder(
            builder: (context, setState) => SettingSlider(
              title: 'Font size',
              value: current,
              min: 12,
              max: 14,
              onChanged: (v) => setState(() => current = v),
            ),
          ),
        ));

        // Distinct meaningful labels (never generic 'Action')
        final decFinder = find.bySemanticsLabel('Decrease Font size');
        final incFinder = find.bySemanticsLabel('Increase Font size');
        expect(decFinder, findsOneWidget);
        expect(incFinder, findsOneWidget);
        expect(find.bySemanticsLabel('Action'), findsNothing);

        // At min boundary (12): decrement disabled (opacity 0.4, tap no-op), increment enabled
        final decTool = find.byType(ToolButton).first;
        final incTool = find.byType(ToolButton).last;
        expect(
          tester.widget<Opacity>(find.descendant(of: decTool, matching: find.byType(Opacity))).opacity,
          equals(0.4),
        );
        expect(
          tester.widget<Opacity>(find.descendant(of: incTool, matching: find.byType(Opacity))).opacity,
          equals(1.0),
        );
        await tester.tap(decTool);
        await tester.pumpAndSettle();
        expect(current, equals(12));

        // Increment to max (14): increment becomes disabled, decrement becomes enabled
        await tester.tap(incTool);
        await tester.pumpAndSettle();
        expect(current, equals(13));
        await tester.tap(incTool);
        await tester.pumpAndSettle();
        expect(current, equals(14));

        expect(
          tester.widget<Opacity>(find.descendant(of: decTool, matching: find.byType(Opacity))).opacity,
          equals(1.0),
        );
        expect(
          tester.widget<Opacity>(find.descendant(of: incTool, matching: find.byType(Opacity))).opacity,
          equals(0.4),
        );
        await tester.tap(incTool);
        await tester.pumpAndSettle();
        expect(current, equals(14));
      } finally {
        semanticsHandle.dispose();
      }
    });
  });

  group('Segmented Controls (Sliding Thumb) & Chips', () {
    testWidgets('SegmentedX uses ONE physically sliding #3A3A3C thumb and 13/w600 labels', (tester) async {
      String selected = 'a';
      await tester.pumpWidget(wrap(
        SizedBox(
          width: 304, // inner width = 300 -> 150 per segment
          child: StatefulBuilder(
            builder: (context, setState) => SegmentedX<String>(
              values: const ['a', 'b'],
              labels: const ['One', 'Two'],
              value: selected,
              onChanged: (v) => setState(() => selected = v),
            ),
          ),
        ),
      ));

      final trackFinder = find.byKey(const Key('segmented_track'));
      final track = tester.widget<Container>(trackFinder);
      final trackDec = track.decoration as BoxDecoration;
      expect(trackDec.border, isNull);
      expect(trackDec.color, equals(const Color(0xFF1C1C1E)));
      expect(tester.getSize(trackFinder).height, equals(36.0));

      // Verify exactly ONE sliding thumb with #3A3A3C fill & radius 16
      final thumbFinder = find.byKey(const Key('segmented_thumb'));
      expect(thumbFinder, findsOneWidget);
      final thumbDec = tester.widget<Container>(thumbFinder).decoration as BoxDecoration;
      expect(thumbDec.color, equals(const Color(0xFF3A3A3C)));
      expect(thumbDec.borderRadius, equals(BorderRadius.circular(16)));

      // Verify 13/w600 label typography
      final oneText = tester.widget<Text>(find.text('One'));
      final twoText = tester.widget<Text>(find.text('Two'));
      expect(oneText.style?.fontSize, equals(13.0));
      expect(oneText.style?.fontWeight, equals(FontWeight.w600));
      expect(oneText.style?.color, equals(const Color(0xFFFFFFFF)));
      expect(twoText.style?.fontSize, equals(13.0));
      expect(twoText.style?.fontWeight, equals(FontWeight.w600));

      final initialLeft = tester.getRect(thumbFinder).left;

      // Tap second segment and verify intermediate physical sliding motion
      await tester.tap(find.text('Two'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final midLeft = tester.getRect(thumbFinder).left;
      expect(midLeft, greaterThan(initialLeft), reason: 'Thumb must physically slide during animation');

      await tester.pumpAndSettle();
      final finalLeft = tester.getRect(thumbFinder).left;
      expect(selected, equals('b'));
      expect(finalLeft, greaterThan(midLeft));
      expect(finalLeft - initialLeft, closeTo(150.0, 0.5));
    });

    testWidgets('SegmentedX respects disableAnimations for instant switch and Segmented wrapper delegates', (tester) async {
      String selected = 'a';
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: buildTheme(Brightness.dark, Settings.i),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 304,
                  child: StatefulBuilder(
                    builder: (context, setState) => Segmented<String>(
                      values: const ['a', 'b'],
                      labels: const ['First', 'Second'],
                      value: selected,
                      onChanged: (v) => setState(() => selected = v),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final thumbFinder = find.byKey(const Key('segmented_thumb'));
      expect(thumbFinder, findsOneWidget);
      final initialLeft = tester.getRect(thumbFinder).left;

      await tester.tap(find.text('Second'));
      await tester.pump(); // Single frame — must snap immediately with disableAnimations: true
      final snappedLeft = tester.getRect(thumbFinder).left;
      expect(selected, equals('b'));
      expect(snappedLeft - initialLeft, closeTo(150.0, 0.5));
    });

    testWidgets('AppChip has no border; unselected is raised, selected is accent', (tester) async {
      bool selected = false;
      await tester.pumpWidget(wrap(
        StatefulBuilder(
          builder: (context, setState) => AppChip(
            label: 'Tag',
            selected: selected,
            onSelected: (v) => setState(() => selected = v),
          ),
        ),
      ));

      final chipFinder = find.byType(AppChip);
      final containerFinder = find.descendant(of: chipFinder, matching: find.byType(Container));
      var dec = tester.widget<Container>(containerFinder).decoration as BoxDecoration;

      expect(dec.border, isNull);
      expect(dec.color, equals(const Color(0xFF1C1C1E)));

      await tester.tap(find.text('Tag'));
      await tester.pumpAndSettle();
      expect(selected, isTrue);

      dec = tester.widget<Container>(containerFinder).decoration as BoxDecoration;
      expect(dec.border, isNull);
      expect(dec.color, equals(const Color(0xFF2D6BFF)));
    });
  });

  group('Bottom Sheet Handle, Top Radius, Fill & Insets', () {
    testWidgets('showSheet renders 36x5 handle, 28dp top radius, #1C1C1E fill, and bottom/keyboard insets', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          builder: (_, child) => MediaQuery(
            data: const MediaQueryData(
              size: Size(400, 800),
              viewPadding: EdgeInsets.only(bottom: 24.0),
              viewInsets: EdgeInsets.only(bottom: 260.0),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => PrimaryButton(
                  'Open Sheet',
                  onTap: () => showSheet(context, builder: (ctx) => const Text('Sheet Content')),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Sheet Content'), findsOneWidget);

      // Grab handle 36x5
      final handleFinder = find.byKey(const Key('sheet_drag_handle'));
      expect(handleFinder, findsOneWidget);
      final handleSize = tester.getSize(handleFinder);
      expect(handleSize.width, equals(36.0));
      expect(handleSize.height, equals(5.0));

      // Top corner radius 28dp & #1C1C1E fill on BottomSheet
      final bottomSheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
      expect(bottomSheet.backgroundColor, equals(const Color(0xFF1C1C1E)));
      final shape = bottomSheet.shape as RoundedRectangleBorder;
      expect(shape.borderRadius, equals(const BorderRadius.vertical(top: Radius.circular(28))));

      // Keyboard viewInsets (260) takes precedence over viewPadding (24)
      final sheetPadding = tester.widget<Padding>(find.byKey(const Key('sheet_padding')));
      expect(sheetPadding.padding, equals(const EdgeInsets.only(bottom: 260.0)));
    });

    testWidgets('showSheet respects navigation-bar-only bottom viewPadding when keyboard is closed', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          builder: (_, child) => MediaQuery(
            data: const MediaQueryData(
              size: Size(400, 800),
              viewPadding: EdgeInsets.only(bottom: 24.0),
              viewInsets: EdgeInsets.zero,
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => PrimaryButton(
                  'Open Nav Sheet',
                  onTap: () => showSheet(context, builder: (ctx) => const Text('Nav Inset Sheet')),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Nav Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Nav Inset Sheet'), findsOneWidget);
      final sheetPadding = tester.widget<Padding>(find.byKey(const Key('sheet_padding')));
      expect(sheetPadding.padding, equals(const EdgeInsets.only(bottom: 24.0)));
    });
  });

  group('Shell Clearance, Tab Bar & Populated Mini Player', () {
    testWidgets('Shell.bottomPadding computes exact clearance for hidden/visible and inset 0/24', (tester) async {
      Future<double> measure({required double bottomInset, required bool miniVisible}) async {
        late double result;
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(viewPadding: EdgeInsets.only(bottom: bottomInset)),
            child: Builder(
              builder: (context) {
                result = Shell.bottomPadding(context, miniPlayerVisible: miniVisible);
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        return result;
      }

      expect(await measure(bottomInset: 0.0, miniVisible: false), equals(96.0));
      expect(await measure(bottomInset: 24.0, miniVisible: false), equals(104.0));
      expect(await measure(bottomInset: 0.0, miniVisible: true), equals(160.0));
      expect(await measure(bottomInset: 24.0, miniVisible: true), equals(168.0));
    });

    testWidgets('Shell applies bottom clearance so last scrollable item clears floating nav and mini player', (tester) async {
      addTearDown(() => Player.i.book = null);
      for (final miniVisible in [false, true]) {
        for (final bottomInset in [0.0, 24.0]) {
          if (miniVisible) {
            Player.i.book = Audiobook(id: 'clear-$bottomInset', title: 'Clearance Audio', tracks: const []);
          } else {
            Player.i.book = null;
          }

          var lastTapped = false;
          final scrollController = ScrollController();

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: const Size(400, 800),
                viewPadding: EdgeInsets.only(bottom: bottomInset),
              ),
              child: MaterialApp(
                theme: buildTheme(Brightness.dark, Settings.i),
                home: Shell(
                  tabs: [
                    ListView.builder(
                      controller: scrollController,
                      padding: EdgeInsets.zero,
                      itemCount: 30,
                      itemBuilder: (_, i) {
                        if (i == 29) {
                          return PrimaryButton('Final Action', onTap: () => lastTapped = true);
                        }
                        return SizedBox(height: 56, child: Text('Row $i'));
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          scrollController.jumpTo(scrollController.position.maxScrollExtent);
          await tester.pumpAndSettle();

          final overlayRect = tester.getRect(find.byKey(const Key('shell_floating_overlay')));
          final lastBtnFinder = find.widgetWithText(PrimaryButton, 'Final Action');
          final lastBtnRect = tester.getRect(lastBtnFinder);

          expect(
            lastBtnRect.bottom,
            lessThanOrEqualTo(overlayRect.top - 16.0 + 0.5),
            reason: 'Last item must sit at least 16dp above floating overlay (miniVisible=$miniVisible, inset=$bottomInset)',
          );

          await tester.tap(lastBtnFinder);
          await tester.pumpAndSettle();
          expect(
            lastTapped,
            isTrue,
            reason: 'Last item must remain tappable without floating overlay interception (miniVisible=$miniVisible, inset=$bottomInset)',
          );

          scrollController.dispose();
        }
      }
    });

    testWidgets('Production Shell/Home search overlay final action clears floating controls and hit-tests cleanly across mini hidden/visible and inset 0/24', (tester) async {
      addTearDown(() {
        Library.i.books.clear();
        AudioLibrary.i.books.clear();
        Player.i.book = null;
        shellTab.value = 0;
      });

      for (final miniVisible in [false, true]) {
        for (final bottomInset in [0.0, 24.0]) {
          Library.i.books.clear();
          AudioLibrary.i.books.clear();
          shellTab.value = 0;

          for (var i = 0; i < 4; i++) {
            Library.i.books.add(
              Book(id: 'home-book-$i', title: 'Audit book $i', format: BookFormat.epub, path: ''),
            );
            AudioLibrary.i.books.add(
              Audiobook(id: 'home-audio-$i', title: 'Audit audio $i', tracks: const []),
            );
          }
          Player.i.book = miniVisible ? AudioLibrary.i.books.first : null;

          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey('home_search_app_${miniVisible}_$bottomInset'),
              theme: buildTheme(Brightness.dark, Settings.i),
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(ctx).copyWith(
                  padding: EdgeInsets.only(bottom: bottomInset),
                  viewPadding: EdgeInsets.only(bottom: bottomInset),
                ),
                child: child!,
              ),
              home: const Shell(),
            ),
          );
          await tester.pumpAndSettle();

          // Expand Home search and enter query with 4 books + 4 audiobooks
          await tester.tap(find.byKey(const Key('home_search_expand_button')));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, 'Audit');
          await tester.pumpAndSettle();

          // Dismiss keyboard while keeping search overlay visible
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();

          final overlayList = find.descendant(
            of: find.byType(HomeSearchResultsOverlay),
            matching: find.byType(ListView),
          );
          expect(overlayList, findsOneWidget);

          await tester.drag(overlayList, const Offset(0, -1200));
          await tester.pumpAndSettle();

          final actionTile = find.ancestor(
            of: find.text('Search online for "Audit"'),
            matching: find.byType(ListTile),
          );
          expect(actionTile, findsOneWidget);

          final tileRect = tester.getRect(actionTile);
          final floatingRect = tester.getRect(find.byKey(const Key('shell_floating_overlay')));

          expect(
            tileRect.bottom,
            lessThanOrEqualTo(floatingRect.top - 16.0 + 0.5),
            reason: 'Real Home search final action hit target must clear floating controls by >=16dp '
                '(miniVisible=$miniVisible, inset=$bottomInset, tile=$tileRect, floating=$floatingRect)',
          );

          // Tap final action: must navigate to DiscoverScreen & dismiss overlay, NOT switch tabs
          await tester.tap(actionTile);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));

          expect(shellTab.value, equals(0), reason: 'Tap must hit search action, not bottom nav bar');
          expect(find.byType(DiscoverScreen), findsOneWidget);
          expect(find.byType(HomeSearchResultsOverlay), findsNothing);
        }
      }
    });

    testWidgets('Production Shell/Home feed clears floating controls without 180dp double-padding or double SafeArea inset', (tester) async {
      addTearDown(() {
        Library.i.books.clear();
        AudioLibrary.i.books.clear();
        Player.i.book = null;
        shellTab.value = 0;
      });

      for (final miniVisible in [false, true]) {
        Library.i.books.clear();
        AudioLibrary.i.books.clear();
        shellTab.value = 0;
        for (var i = 0; i < 4; i++) {
          Library.i.books.add(
            Book(id: 'feed-book-$i', title: 'Feed book $i', format: BookFormat.epub, path: ''),
          );
        }
        Player.i.book = miniVisible
            ? Audiobook(id: 'feed-audio', title: 'Feed audio', tracks: const [])
            : null;

        const double bottomInset = 24.0;
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('home_feed_app_$miniVisible'),
            theme: buildTheme(Brightness.dark, Settings.i),
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(
                padding: const EdgeInsets.only(bottom: bottomInset),
                viewPadding: const EdgeInsets.only(bottom: bottomInset),
              ),
              child: child!,
            ),
            home: const Shell(),
          ),
        );
        await tester.pumpAndSettle();

        // 1. No 180dp duplicate spacer inside HomeScreen when mounted under Shell
        final legacySpacer = find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byWidgetPredicate((w) => w is SizedBox && w.height == 180.0),
        );
        expect(
          legacySpacer,
          findsNothing,
          reason: 'Home feed under Shell must omit the 180dp spacer to avoid double-padding',
        );

        // 2. Actual inset consumption: Home scroll viewport ends at height - clearance (not height - clearance - 24)
        final expectedClearance = miniVisible ? 168.0 : 104.0;
        final scrollViewFinder = find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(SingleChildScrollView),
        );
        final scrollRect = tester.getRect(scrollViewFinder);
        final shellRect = tester.getRect(find.byType(Shell));
        expect(
          shellRect.bottom - scrollRect.bottom,
          closeTo(expectedClearance, 0.5),
          reason: 'Home viewport bottom clearance must equal exact Shell clearance ($expectedClearance) without double SafeArea bottom inset',
        );

        // 3. Scroll Home feed to bottom: end item (RecentlyAddedCarousel) clears floating controls & is interactive
        await tester.drag(scrollViewFinder, const Offset(0, -1500));
        await tester.pumpAndSettle();

        final seeAllFinder = find.text('See all');
        expect(seeAllFinder, findsOneWidget);
        final seeAllRect = tester.getRect(seeAllFinder);
        final floatingRect = tester.getRect(find.byKey(const Key('shell_floating_overlay')));
        expect(seeAllRect.bottom, lessThanOrEqualTo(floatingRect.top - 16.0 + 0.5));

        await tester.tap(seeAllFinder);
        await tester.pumpAndSettle();
        expect(shellTab.value, equals(1), reason: 'End-of-feed See all action must be reachable and switch to Library tab');
      }
    });

    testWidgets('Standalone HomeScreen outside Shell retains its 180dp bottom spacer', (tester) async {
      addTearDown(() {
        Library.i.books.clear();
        AudioLibrary.i.books.clear();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final standaloneSpacer = find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byWidgetPredicate((w) => w is SizedBox && w.height == 180.0),
      );
      expect(
        standaloneSpacer,
        findsOneWidget,
        reason: 'Standalone HomeScreen outside Shell must keep its 180dp bottom spacer',
      );
    });

    testWidgets('Populated FloatingMiniPlayer enforces >=44dp play/close targets, semantics, and zero overflow at 1.3x scale on actual 360dp viewport', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final semanticsHandle = tester.ensureSemantics();
      try {
        Player.i.book = Audiobook(
          id: 'audit-book',
          title: 'A Remarkably Long Audiobook Title That Must Ellipsize Cleanly',
          tracks: const [],
        );
        addTearDown(() => Player.i.book = null);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(Brightness.dark, Settings.i),
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FloatingMiniPlayer(onDismiss: () {}),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'FloatingMiniPlayer must not overflow at 1.3x text scale on 360dp logical viewport');
        // Assert actual rendered logical width is constrained to 360dp viewport minus 32dp horizontal padding
        final miniSize = tester.getSize(find.byType(FloatingMiniPlayer));
        expect(miniSize.width, closeTo(328.0, 0.5));
        expect(miniSize.width, lessThanOrEqualTo(360.0));

        // Play/Pause button >= 44x44
        final playBtn = find
            .ancestor(of: find.byIcon(AppIcons.play), matching: find.byType(GestureDetector))
            .first;
        expect(tester.getSize(playBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(playBtn).height, greaterThanOrEqualTo(44.0));

        // Close button >= 44x44
        final closeBtn = find
            .ancestor(of: find.byIcon(AppIcons.close), matching: find.byType(GestureDetector))
            .first;
        expect(tester.getSize(closeBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(closeBtn).height, greaterThanOrEqualTo(44.0));

        // Dynamic semantic labels
        expect(
          find.bySemanticsLabel('Play A Remarkably Long Audiobook Title That Must Ellipsize Cleanly'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Dismiss mini player'), findsOneWidget);
      } finally {
        Player.i.book = null;
        semanticsHandle.dispose();
      }
    });

    testWidgets('Tab bar has no background pill and uses LucideIcons600 for active tab', (tester) async {
      await tester.pumpWidget(wrap(const Shell(), center: false));

      final homeIcon = tester.widget<Icon>(find.byIcon(AppIcons.homeActive));
      expect(homeIcon.color, equals(const Color(0xFF5B8DFF)));

      final libraryIcon = tester.widget<Icon>(find.byIcon(AppIcons.library));
      expect(libraryIcon.color, equals(const Color(0x9EFFFFFF)));

      final pills = tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer)).where((c) {
        final dec = c.decoration as BoxDecoration?;
        return dec?.color == const Color(0x292D6BFF);
      });
      expect(pills, isEmpty, reason: 'Active tab must not have a background pill/box');
    });
  });

  group('SettingsTileIcon, ListRowX, LargeTitleScaffold', () {
    testWidgets('SettingsTileIcon renders 30x30 rounded square', (tester) async {
      await tester.pumpWidget(wrap(
        const SettingsTileIcon(icon: AppIcons.settings, color: Color(0xFF2D6BFF)),
      ));

      final size = tester.getSize(find.byType(SettingsTileIcon));
      expect(size.width, equals(30.0));
      expect(size.height, equals(30.0));
    });

    testWidgets('ListRowX uses 16/w600 title, 13 subtitle, and aligns divider to text start for 0/30/40dp leading', (tester) async {
      var tapped = false;
      await tester.pumpWidget(wrap(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListRowX(
              title: 'Plain Row',
              subtitle: 'No leading widget',
              showDivider: true,
              onTap: () => tapped = true,
            ),
            const ListRowX(
              title: 'Settings Row',
              subtitle: '30dp icon tile',
              leading: SettingsTileIcon(icon: AppIcons.settings, color: Color(0xFF2D6BFF)),
              showDivider: true,
            ),
            const ListRowX(
              title: 'Cover Row',
              subtitle: '40dp book cover',
              leading: SizedBox(width: 40, height: 60),
              showDivider: true,
            ),
          ],
        ),
        center: false,
      ));

      final plainTitle = tester.widget<Text>(find.text('Plain Row'));
      expect(plainTitle.style?.fontSize, equals(16.0));
      expect(plainTitle.style?.fontWeight, equals(FontWeight.w600));

      final plainSub = tester.widget<Text>(find.text('No leading widget'));
      expect(plainSub.style?.fontSize, equals(13.0));

      final dividers = find.byKey(const Key('list_row_divider'));
      expect(dividers, findsNWidgets(3));

      // Verify divider start aligns exactly with title text start for all 3 leading widths
      expect(tester.getRect(dividers.at(0)).left, closeTo(tester.getRect(find.text('Plain Row')).left, 0.5));
      expect(tester.getRect(dividers.at(0)).left, closeTo(16.0, 0.5));

      expect(tester.getRect(dividers.at(1)).left, closeTo(tester.getRect(find.text('Settings Row')).left, 0.5));
      expect(tester.getRect(dividers.at(1)).left, closeTo(60.0, 0.5));

      expect(tester.getRect(dividers.at(2)).left, closeTo(tester.getRect(find.text('Cover Row')).left, 0.5));
      expect(tester.getRect(dividers.at(2)).left, closeTo(70.0, 0.5));

      await tester.tap(find.text('Plain Row'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets('LargeTitleScaffold expands 34/w800 left-aligned and collapses to centered 17/w600 glass header', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(wrap(
        LargeTitleScaffold(
          title: 'Library',
          controller: controller,
          actions: [
            IconCircleButton(icon: AppIcons.search, tooltip: 'Search', onPressed: () {}),
          ],
          slivers: const [
            SliverToBoxAdapter(child: SizedBox(height: 1400)),
          ],
        ),
        center: false,
      ));

      // Expanded state: 34/w800, left-aligned at 20dp, no glass bar
      final expandedTitleFinder = find.text('Library');
      expect(expandedTitleFinder, findsOneWidget);
      final expandedText = tester.widget<Text>(expandedTitleFinder);
      expect(expandedText.style?.fontSize, equals(34.0));
      expect(expandedText.style?.fontWeight, equals(FontWeight.w800));
      expect(tester.getRect(expandedTitleFinder).left, closeTo(20.0, 0.5));
      expect(find.byKey(const Key('large_title_glass_bar')), findsNothing);

      // Collapsed state: 17/w600, centered at viewport width / 2 (400.0), glass bar visible
      controller.jumpTo(250);
      await tester.pumpAndSettle();

      final collapsedTitleFinder = find.text('Library');
      expect(collapsedTitleFinder, findsOneWidget);
      final collapsedText = tester.widget<Text>(collapsedTitleFinder);
      expect(collapsedText.style?.fontSize, equals(17.0));
      expect(collapsedText.style?.fontWeight, equals(FontWeight.w600));
      expect(tester.getRect(collapsedTitleFinder).center.dx, closeTo(400.0, 1.0));
      expect(find.byKey(const Key('large_title_glass_bar')), findsOneWidget);
    });

    testWidgets('LargeTitleScaffold respects disableAnimations with instant full-opacity swap', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(800, 600), disableAnimations: true),
          child: MaterialApp(
            theme: buildTheme(Brightness.dark, Settings.i),
            home: LargeTitleScaffold(
              title: 'Reduced Motion',
              controller: controller,
              slivers: const [
                SliverToBoxAdapter(child: SizedBox(height: 1400)),
              ],
            ),
          ),
        ),
      );

      // Scroll just past collapse threshold (65% of 64dp = ~45dp)
      controller.jumpTo(50);
      await tester.pump();

      final titleFinder = find.text('Reduced Motion');
      expect(titleFinder, findsOneWidget);
      expect(tester.widget<Text>(titleFinder).style?.fontSize, equals(17.0));
      final opacityWidget = tester.widget<Opacity>(
        find.ancestor(of: titleFinder, matching: find.byType(Opacity)).first,
      );
      expect(opacityWidget.opacity, equals(1.0), reason: 'Reduced motion must swap instantly at opacity 1.0');
    });
  });
}
