import 'package:booktok/core/glass.dart';
import 'package:booktok/core/icons.dart';
import 'package:booktok/core/motion.dart';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/core/type.dart';
import 'package:booktok/core/ui.dart';
import 'package:booktok/screens/debug/gallery_screen.dart';
import 'package:booktok/widgets/library_filter_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late bool origAllowRuntimeFetching;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    origAllowRuntimeFetching = GoogleFonts.config.allowRuntimeFetching;
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  tearDownAll(() {
    GoogleFonts.config.allowRuntimeFetching = origAllowRuntimeFetching;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Settings.i.zen = true;
  });

  Future<void> setViewport(
    WidgetTester tester, {
    required double width,
    double height = 800,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = Size(width, height);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget buildHostedApp(
    Widget child, {
    double textScale = 1.0,
    bool disableAnimations = false,
    TextDirection textDirection = TextDirection.ltr,
    EdgeInsets viewInsets = EdgeInsets.zero,
  }) {
    return MaterialApp(
      theme: buildTheme(Brightness.dark, Settings.i),
      builder: (context, widget) {
        final mq = MediaQuery.of(context);
        return Directionality(
          textDirection: textDirection,
          child: MediaQuery(
            data: mq.copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: disableAnimations,
              viewInsets: viewInsets,
            ),
            child: widget!,
          ),
        );
      },
      home: child,
    );
  }

  Widget buildProductionGalleryHost() {
    // Exact host structure from lib/screens/settings_screen.dart:318-321
    return Scaffold(
      appBar: AppBar(title: const AppTitle('Component gallery')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: const [ComponentGalleryScreen()],
      ),
    );
  }

  group('D-DEV-01: SectionTitle responsive wrapping & trailing action', () {
    for (final width in [360.0, 384.0]) {
      for (final scale in [1.0, 1.3]) {
        testWidgets(
          'renders full Gallery heading without overflow at ${width.toInt()}dp scale $scale',
          (tester) async {
            await setViewport(tester, width: width);
            await tester.pumpWidget(
              buildHostedApp(
                Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                    children: const [
                      SectionTitle(title: 'Bottom Sheet (36x5 Grab Handle)'),
                    ],
                  ),
                ),
                textScale: scale,
              ),
            );
            await tester.pump();

            final titleFinder = find.text('Bottom Sheet (36x5 Grab Handle)');
            expect(titleFinder, findsOneWidget);

            final textWidget = tester.widget<Text>(titleFinder);
            expect(textWidget.style?.fontSize, equals(22.0));
            expect(textWidget.style?.fontWeight, equals(FontWeight.w700));

            final rect = tester.getRect(titleFinder);
            expect(rect.left, greaterThanOrEqualTo(20.0 - 0.5));
            expect(rect.right, lessThanOrEqualTo(width - 20.0 + 0.5));
          },
        );

        testWidgets(
          'preserves trailing action separation and tap at ${width.toInt()}dp scale $scale',
          (tester) async {
            await setViewport(tester, width: width);
            var tapped = false;
            await tester.pumpWidget(
              buildHostedApp(
                Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                    children: [
                      SectionTitle(
                        title: 'Bottom Sheet (36x5 Grab Handle)',
                        trailing: Text(
                          'See all',
                          style: AppType.subhead(color: const Color(0xFF5B8DFF)),
                        ),
                        onTrailingTap: () => tapped = true,
                      ),
                    ],
                  ),
                ),
                textScale: scale,
              ),
            );
            await tester.pump();

            final titleRect = tester.getRect(find.text('Bottom Sheet (36x5 Grab Handle)'));
            final trailingFinder = find.text('See all');
            final trailingRect = tester.getRect(trailingFinder);

            expect(titleRect.right, lessThanOrEqualTo(trailingRect.left - 8.0));
            expect(trailingRect.right, lessThanOrEqualTo(width - 20.0 + 0.5));

            await tester.tap(trailingFinder);
            await tester.pump();
            expect(tapped, isTrue);
          },
        );
      }
    }
  });

  group('D-DEV-02: SecondaryButton bounded, unconstrained, intrinsic, RTL & interaction', () {
    for (final width in [360.0, 384.0]) {
      for (final scale in [1.0, 1.3]) {
        testWidgets(
          'fits inside constrained two-column Expanded row with enabled semantics at ${width.toInt()}dp scale $scale',
          (tester) async {
            final semHandle = tester.ensureSemantics();
            try {
              await setViewport(tester, width: width);
              var confirmTapped = false;
              var iconTapped = false;
              await tester.pumpWidget(
                buildHostedApp(
                  Scaffold(
                    body: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GlassCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: SecondaryButton(
                                    label: 'Show Toast',
                                    onPressed: () {},
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: SecondaryButton(
                                    label: 'Show Confirm',
                                    onPressed: () => confirmTapped = true,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: SecondaryButton(
                                    label: 'Secondary Button',
                                    icon: AppIcons.bookmark,
                                    onPressed: () => iconTapped = true,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: SecondaryButton(
                                    label: 'Disabled Button',
                                    icon: AppIcons.bookOpen,
                                    onPressed: null,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  textScale: scale,
                ),
              );
              await tester.pump();

              final confirmBtn = find.widgetWithText(SecondaryButton, 'Show Confirm');
              expect(confirmBtn, findsOneWidget);
              expect(tester.getSize(confirmBtn).height, greaterThanOrEqualTo(44.0));
              expect(tester.getSize(confirmBtn).width, greaterThanOrEqualTo(44.0));

              // Meaningful enabled & disabled accessible semantics + tap action assertions.
              final confirmSemFinder = find.bySemanticsLabel('Show Confirm');
              expect(confirmSemFinder, findsOneWidget);
              expect(
                tester.getSemantics(confirmSemFinder),
                matchesSemantics(
                  label: 'Show Confirm',
                  isButton: true,
                  hasEnabledState: true,
                  isEnabled: true,
                  hasTapAction: true,
                ),
              );

              expect(
                tester.getSemantics(find.bySemanticsLabel('Disabled Button')),
                matchesSemantics(
                  label: 'Disabled Button',
                  isButton: true,
                  hasEnabledState: true,
                  isEnabled: false,
                  hasTapAction: false,
                ),
              );

              await tester.tap(confirmBtn);
              await tester.pump();
              expect(confirmTapped, isTrue);

              await tester.tap(find.widgetWithText(SecondaryButton, 'Secondary Button'));
              await tester.pump();
              expect(iconTapped, isTrue);
            } finally {
              semHandle.dispose();
            }
          },
        );
      }
    }

    testWidgets('works inside unbounded Row (podcasts_view pattern), UnconstrainedBox and RTL', (tester) async {
      await setViewport(tester, width: 384);
      var notesTapped = false;
      var unconstTapped = false;

      await tester.pumpWidget(
        buildHostedApp(
          Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconCircleButton(
                      icon: AppIcons.more,
                      size: 48,
                      tooltip: 'More options',
                      onPressed: () {},
                    ),
                    const SizedBox(width: 10),
                    SecondaryButton(
                      label: 'Notes',
                      icon: AppIcons.edit,
                      height: 48,
                      onPressed: () => notesTapped = true,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                UnconstrainedBox(
                  child: SecondaryButton(
                    label: 'Unconstrained',
                    icon: AppIcons.sparkles,
                    onPressed: () => unconstTapped = true,
                  ),
                ),
                const SizedBox(height: 16),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: SecondaryButton(
                    label: 'RTL Action',
                    icon: AppIcons.bookmark,
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final notesBtn = find.widgetWithText(SecondaryButton, 'Notes');
      expect(notesBtn, findsOneWidget);
      expect(tester.getSize(notesBtn).width, lessThan(220.0));
      expect(tester.getSize(notesBtn).height, equals(48.0));

      // Verify 8dp icon gap preserved in LTR.
      final iconRect = tester.getRect(find.descendant(of: notesBtn, matching: find.byIcon(AppIcons.edit)));
      final textRect = tester.getRect(find.descendant(of: notesBtn, matching: find.text('Notes')));
      expect(textRect.left - iconRect.right, closeTo(8.0, 0.5));

      // Verify icon sits to the right of text in RTL with 8dp gap.
      final rtlBtn = find.widgetWithText(SecondaryButton, 'RTL Action');
      final rtlIconRect = tester.getRect(find.descendant(of: rtlBtn, matching: find.byIcon(AppIcons.bookmark)));
      final rtlTextRect = tester.getRect(find.descendant(of: rtlBtn, matching: find.text('RTL Action')));
      expect(rtlIconRect.left - rtlTextRect.right, closeTo(8.0, 0.5));

      await tester.tap(notesBtn);
      await tester.pump();
      expect(notesTapped, isTrue);

      await tester.tap(find.widgetWithText(SecondaryButton, 'Unconstrained'));
      await tester.pump();
      expect(unconstTapped, isTrue);
    });

    testWidgets('works inside IntrinsicWidth, IntrinsicHeight and shrink-wraps in loose Column', (tester) async {
      await setViewport(tester, width: 384);
      var intrinsicTapped = false;
      var looseTapped = false;

      await tester.pumpWidget(
        buildHostedApp(
          Scaffold(
            body: Column(
              children: [
                IntrinsicHeight(
                  child: IntrinsicWidth(
                    child: SecondaryButton(
                      label: 'Browse free audiobooks',
                      icon: AppIcons.sparkles,
                      onPressed: () => intrinsicTapped = true,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: 'Reset filters',
                  onPressed: () => looseTapped = true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final intrinsicBtn = find.widgetWithText(SecondaryButton, 'Browse free audiobooks');
      final looseBtn = find.widgetWithText(SecondaryButton, 'Reset filters');
      expect(tester.getSize(looseBtn).width, lessThan(300.0));

      await tester.tap(intrinsicBtn);
      await tester.tap(looseBtn);
      await tester.pump();
      expect(intrinsicTapped, isTrue);
      expect(looseTapped, isTrue);
    });

    testWidgets('preserves press scale/fill/cancel, reduced motion and disabled state', (tester) async {
      await setViewport(tester, width: 384);
      var tapCount = 0;

      await tester.pumpWidget(
        buildHostedApp(
          Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SecondaryButton(
                    label: 'Active',
                    onPressed: () => tapCount++,
                  ),
                  const SizedBox(height: 12),
                  const SecondaryButton(
                    label: 'Disabled',
                    onPressed: null,
                  ),
                ],
              ),
            ),
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      final activeBtn = find.widgetWithText(SecondaryButton, 'Active');
      final disabledBtn = find.widgetWithText(SecondaryButton, 'Disabled');

      final disabledOpacity = tester.widget<Opacity>(
        find.descendant(of: disabledBtn, matching: find.byType(Opacity)).first,
      );
      expect(disabledOpacity.opacity, equals(0.4));
      await tester.tap(disabledBtn);
      await tester.pump();

      final animScaleBefore = tester.widget<AnimatedScale>(
        find.descendant(of: activeBtn, matching: find.byType(AnimatedScale)),
      );
      expect(animScaleBefore.duration, equals(Duration.zero));
      expect(animScaleBefore.scale, equals(1.0));

      final gesture = await tester.startGesture(tester.getCenter(activeBtn));
      await tester.pump();

      final animScaleDown = tester.widget<AnimatedScale>(
        find.descendant(of: activeBtn, matching: find.byType(AnimatedScale)),
      );
      expect(animScaleDown.scale, equals(AppMotion.pressScale));

      final containerDown = tester.widget<Container>(
        find.descendant(of: activeBtn, matching: find.byType(Container)).first,
      );
      final tokens = Tokens.of(tester.element(activeBtn));
      expect((containerDown.decoration as BoxDecoration).color, equals(tokens.thumb));

      await gesture.moveBy(const Offset(0, 200));
      await gesture.cancel();
      await tester.pump();

      final animScaleCancel = tester.widget<AnimatedScale>(
        find.descendant(of: activeBtn, matching: find.byType(AnimatedScale)),
      );
      expect(animScaleCancel.scale, equals(1.0));
      final containerCancel = tester.widget<Container>(
        find.descendant(of: activeBtn, matching: find.byType(Container)).first,
      );
      expect((containerCancel.decoration as BoxDecoration).color, equals(tokens.raised));
      expect(tapCount, equals(0));
    });
  });

  group('D-SWEEP-01: PrimaryButton responsive, loading/icon/disabled/press/cancel/semantics/RTL & callers', () {
    for (final width in [360.0, 384.0]) {
      for (final scale in [1.0, 1.3]) {
        testWidgets(
          'wraps long PrimaryButton labels naturally without overflow at ${width.toInt()}dp scale $scale',
          (tester) async {
            final semHandle = tester.ensureSemantics();
            try {
              await setViewport(tester, width: width);
              var ghostTapped = false;
              var sheetTapped = false;
              await tester.pumpWidget(
                buildHostedApp(
                  Scaffold(
                    body: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GlassCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PrimaryButton(
                              'Primary Ghost (Borderless)',
                              ghost: true,
                              expand: true,
                              onTap: () => ghostTapped = true,
                            ),
                            const SizedBox(height: 12),
                            PrimaryButton(
                              'Show Contract Bottom Sheet',
                              icon: AppIcons.sparkles,
                              expand: true,
                              onTap: () => sheetTapped = true,
                            ),
                            const SizedBox(height: 12),
                            const PrimaryButton(
                              'Loading Action',
                              loading: true,
                              expand: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  textScale: scale,
                ),
              );
              await tester.pump();

              final ghostFinder = find.widgetWithText(PrimaryButton, 'Primary Ghost (Borderless)');
              final sheetFinder = find.widgetWithText(PrimaryButton, 'Show Contract Bottom Sheet');
              final loadFinder = find.widgetWithText(PrimaryButton, 'Loading Action');

              expect(tester.getSize(ghostFinder).height, greaterThanOrEqualTo(50.0));
              expect(tester.getSize(sheetFinder).height, greaterThanOrEqualTo(50.0));
              expect(find.descendant(of: loadFinder, matching: find.byType(CircularProgressIndicator)), findsOneWidget);

              // Accessible names + tap action preserved cleanly.
              expect(
                tester.getSemantics(find.bySemanticsLabel('Primary Ghost (Borderless)')),
                matchesSemantics(
                  label: 'Primary Ghost (Borderless)',
                  isButton: true,
                  hasEnabledState: true,
                  isEnabled: true,
                  hasTapAction: true,
                ),
              );

              expect(
                tester.getSemantics(find.bySemanticsLabel('Loading Action')),
                matchesSemantics(
                  label: 'Loading Action',
                  isButton: true,
                  hasEnabledState: true,
                  isEnabled: false,
                  hasTapAction: false,
                ),
              );

              await tester.tap(ghostFinder);
              await tester.tap(sheetFinder);
              await tester.pump();
              expect(ghostTapped, isTrue);
              expect(sheetTapped, isTrue);
            } finally {
              semHandle.dispose();
            }
          },
        );
      }
    }

    testWidgets('PrimaryButton handles bounded, unbounded Row, UnconstrainedBox, Intrinsic, RTL, press/cancel & disabled', (tester) async {
      await setViewport(tester, width: 384);
      var tapCount = 0;
      var rowTapped = false;

      await tester.pumpWidget(
        buildHostedApp(
          Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PrimaryButton(
                      'Play',
                      icon: AppIcons.play,
                      onTap: () => rowTapped = true,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                UnconstrainedBox(
                  child: PrimaryButton(
                    'Unconstrained Primary',
                    icon: AppIcons.download,
                    onTap: () => tapCount++,
                  ),
                ),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: IntrinsicWidth(
                    child: PrimaryButton(
                      'Intrinsic Primary',
                      icon: AppIcons.sparkles,
                      onTap: () {},
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: PrimaryButton(
                    'RTL Primary',
                    icon: AppIcons.sparkles,
                    onTap: () {},
                  ),
                ),
                const SizedBox(height: 12),
                const PrimaryButton('Disabled Primary'),
              ],
            ),
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      // Exact 50dp height at 1.0x single-line.
      final playBtn = find.widgetWithText(PrimaryButton, 'Play');
      expect(tester.getSize(playBtn).height, equals(50.0));
      await tester.tap(playBtn);
      await tester.pump();
      expect(rowTapped, isTrue);

      // RTL icon sits right of text with 8dp gap.
      final rtlBtn = find.widgetWithText(PrimaryButton, 'RTL Primary');
      final rtlIconRect = tester.getRect(find.descendant(of: rtlBtn, matching: find.byIcon(AppIcons.sparkles)));
      final rtlTextRect = tester.getRect(find.descendant(of: rtlBtn, matching: find.text('RTL Primary')));
      expect(rtlIconRect.left - rtlTextRect.right, closeTo(8.0, 0.5));

      // Press scale/fill and cancel reset (with reduced motion Duration.zero).
      final unconstBtn = find.widgetWithText(PrimaryButton, 'Unconstrained Primary');
      final gesture = await tester.startGesture(tester.getCenter(unconstBtn));
      await tester.pump();
      final downScale = tester.widget<AnimatedScale>(
        find.descendant(of: unconstBtn, matching: find.byType(AnimatedScale)),
      );
      expect(downScale.scale, equals(AppMotion.pressScale));
      expect(downScale.duration, equals(Duration.zero));
      await gesture.moveBy(const Offset(0, 200));
      await gesture.cancel();
      await tester.pump();
      final cancelScale = tester.widget<AnimatedScale>(
        find.descendant(of: unconstBtn, matching: find.byType(AnimatedScale)),
      );
      expect(cancelScale.scale, equals(1.0));
      expect(tapCount, equals(0));

      // Disabled opacity 0.4.
      final disabledBtn = find.widgetWithText(PrimaryButton, 'Disabled Primary');
      final opacity = tester.widget<Opacity>(
        find.descendant(of: disabledBtn, matching: find.byType(Opacity)).first,
      );
      expect(opacity.opacity, equals(0.4));
    });
  });

  group('D-SWEEP-02: TextButtonX, AppChip & ToolButton constrained layout', () {
    testWidgets('fit inside narrow width at 1.3x scale without overflow and preserve semantics', (tester) async {
      final semHandle = tester.ensureSemantics();
      try {
        await setViewport(tester, width: 360);
        await tester.pumpWidget(
          buildHostedApp(
            Scaffold(
              body: SizedBox(
                width: 140,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextButtonX(label: 'Long Text Button Label', icon: AppIcons.search, onPressed: () {}),
                    const SizedBox(height: 8),
                    AppChip(label: 'Long Filter Chip Label', icon: AppIcons.bookOpen, selected: true, onSelected: (_) {}),
                    const SizedBox(height: 8),
                    ToolButton(AppIcons.plus, label: 'Long Tool Label', onTap: () {}),
                  ],
                ),
              ),
            ),
            textScale: 1.3,
          ),
        );
        await tester.pump();

        expect(
          tester.getSemantics(find.bySemanticsLabel('Long Text Button Label')),
          matchesSemantics(
            label: 'Long Text Button Label',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Long Filter Chip Label')),
          matchesSemantics(
            label: 'Long Filter Chip Label',
            isButton: true,
            hasSelectedState: true,
            isSelected: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Long Tool Label')),
          matchesSemantics(
            label: 'Long Tool Label',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
      } finally {
        semHandle.dispose();
      }
    });
  });

  group('D-SWEEP-03: PromptX, ConfirmX & LibraryFilterSheet at 360dp scale 1.3 + keyboard insets', () {
    testWidgets('PromptX opens with Material ancestor, types, submits (OK & keyboard) and cancels under keyboard insets', (tester) async {
      await setViewport(tester, width: 360, height: 640);
      String? lastResult = 'unset';

      await tester.pumpWidget(
        buildHostedApp(
          Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: PrimaryButton(
                  'Open Prompt',
                  onTap: () async {
                    lastResult = await PromptX.show(
                      context,
                      title: 'New collection',
                      hint: 'Name',
                    );
                  },
                ),
              ),
            ),
          ),
          textScale: 1.3,
          viewInsets: const EdgeInsets.only(bottom: 260),
        ),
      );
      await tester.pump();

      // 1. Open, type, and tap OK.
      await tester.tap(find.text('Open Prompt'));
      await tester.pumpAndSettle();
      expect(find.text('New collection'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Sci-Fi Classics');
      await tester.pump();
      await tester.tap(find.widgetWithText(PrimaryButton, 'OK'));
      await tester.pumpAndSettle();
      expect(find.text('New collection'), findsNothing);
      expect(lastResult, equals('Sci-Fi Classics'));

      // 2. Open, type, and submit via keyboard action.
      await tester.tap(find.text('Open Prompt'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Mystery');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('New collection'), findsNothing);
      expect(lastResult, equals('Mystery'));

      // 3. Open and Cancel -> returns null.
      await tester.tap(find.text('Open Prompt'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(SecondaryButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('New collection'), findsNothing);
      expect(lastResult, isNull);
    });

    testWidgets('ConfirmX and LibraryFilterSheet render cleanly at 360dp scale 1.3 and return expected cancel/confirm values', (tester) async {
      await setViewport(tester, width: 360, height: 800);
      bool? confirmRes;

      await tester.pumpWidget(
        buildHostedApp(
          Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PrimaryButton(
                      'Open Confirm',
                      onTap: () async {
                        confirmRes = await ConfirmX.show(
                          context,
                          title: 'Delete Book?',
                          message: 'This will remove the file from your local library.',
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      'Open Filter',
                      onTap: () => showSheet(
                        context,
                        builder: (_) => LibraryFilterSheet(
                          initialFilter: LibraryFilterState(),
                          onApply: (_) {},
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          textScale: 1.3,
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Open Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Book?'), findsOneWidget);
      await tester.tap(find.widgetWithText(SecondaryButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(confirmRes, isFalse);

      await tester.tap(find.text('Open Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(PrimaryButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(confirmRes, isTrue);

      await tester.tap(find.text('Open Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Filter & Search'), findsOneWidget);
      await tester.tap(find.widgetWithText(SecondaryButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Filter & Search'), findsNothing);
    });
  });

  group('Production ComponentGalleryScreen full sweep & interactive smoke', () {
    for (final width in [360.0, 384.0]) {
      for (final scale in [1.0, 1.3]) {
        testWidgets(
          'full Gallery scrolls cleanly without overflow and keeps full labels readable at ${width.toInt()}dp scale $scale',
          (tester) async {
            await setViewport(tester, width: width, height: 800);
            await tester.pumpWidget(
              buildHostedApp(
                buildProductionGalleryHost(),
                textScale: scale,
              ),
            );
            await tester.pump();

            final scrollable = find.byType(Scrollable).first;

            // Scroll through every section so every widget lays out cleanly.
            for (final checkpoint in [
              'Buttons',
              'Controls & Inputs',
              'List Rows & Settings Tiles',
              'Settings Tile Palette',
              'Bottom Sheet (36x5 Grab Handle)',
              'Large Title Scaffold (§5)',
              'Progress & Skeletons',
              'Dialogs & Feedback',
              'No Books Found',
            ]) {
              await tester.scrollUntilVisible(
                find.text(checkpoint),
                300,
                scrollable: scrollable,
              );
              await tester.pump();
              expect(find.text(checkpoint), findsOneWidget);
            }

            // Verify both Show Toast and Show Confirm retain complete unclipped single-line labels.
            for (final label in ['Show Toast', 'Show Confirm']) {
              final textFinder = find.text(label);
              expect(textFinder, findsOneWidget);
              final textWidget = tester.widget<Text>(textFinder);
              final painter = TextPainter(
                text: TextSpan(text: label, style: textWidget.style),
                maxLines: 1,
                textDirection: TextDirection.ltr,
                textScaler: TextScaler.linear(scale),
              )..layout();
              final painterWidth = painter.width;
              painter.dispose();
              final renderedWidth = tester.getSize(textFinder).width;
              expect(
                renderedWidth + 1.0,
                greaterThanOrEqualTo(painterWidth),
                reason: 'Gallery button "$label" must not truncate/ellipsize at ${width.toInt()}dp scale $scale',
              );
            }
          },
        );
      }
    }

    testWidgets('Gallery Contract Sheet, Show Toast and Show Confirm (cancel) work at 360dp scale 1.3', (tester) async {
      await setViewport(tester, width: 360, height: 800);
      await tester.pumpWidget(
        buildHostedApp(
          buildProductionGalleryHost(),
          textScale: 1.3,
        ),
      );
      await tester.pump();

      final scrollable = find.byType(Scrollable).first;

      // 1. Contract Bottom Sheet open & dismiss.
      await tester.scrollUntilVisible(
        find.text('Show Contract Bottom Sheet'),
        300,
        scrollable: scrollable,
      );
      await tester.pump();
      await tester.tap(find.text('Show Contract Bottom Sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Modal Bottom Sheet'), findsOneWidget);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Dismiss'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Modal Bottom Sheet'), findsNothing);

      // 2. Show Toast.
      await tester.scrollUntilVisible(
        find.text('Show Toast'),
        300,
        scrollable: scrollable,
      );
      await tester.pump();
      await tester.tap(find.text('Show Toast'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('This is a floating glass toast!'), findsOneWidget);
      // Let toast auto-dismiss cleanly so no pending timers leak.
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 500));

      // 3. Show Confirm open & Cancel.
      await tester.scrollUntilVisible(
        find.text('Show Confirm'),
        300,
        scrollable: scrollable,
      );
      await tester.pump();
      await tester.tap(find.text('Show Confirm'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Delete Book?'), findsOneWidget);
      await tester.tap(find.widgetWithText(SecondaryButton, 'Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Delete Book?'), findsNothing);
    });
  });
}
