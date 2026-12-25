import 'dart:convert';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/core/type.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
  });

  test('Tokens legacy getters map to Zen values and background is pure black', () {
    final theme = buildTheme(Brightness.dark, Settings.i);
    final t = theme.extension<Tokens>()!;

    expect(t.zen, isTrue);
    expect(t.bg, equals(const Color(0xFF000000)));
    expect(t.accent, equals(const Color(0xFF2D6BFF)));
    expect(t.surface, equals(t.surfaceSolid));
    expect(t.ink, equals(t.textPrimary));
    expect(t.muted, equals(t.textSecondary));
    expect(t.line, equals(t.edge));
  });

  testWidgets('mono returns Inter with tabular figures', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark, Settings.i),
        home: Builder(
          builder: (context) {
            final style = mono(context, size: 14);
            expect(style.fontFamily, contains('Inter'));
            expect(
              style.fontFeatures,
              contains(const FontFeature.tabularFigures()),
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  });

  test('stored legacy preferences load without crash and zen remains forced true', () async {
    SharedPreferences.setMockInitialValues({
      'settings': jsonEncode({
        'zen': false,
        'mono': true,
        'radius': 12.0,
        'accent': 0xFFFF5A1F,
        'uiFont': 'monospace',
      }),
    });

    await Settings.i.load();

    expect(Settings.i.zen, isTrue); // Forced Zen
    expect(Settings.i.mono, isTrue); // Legacy stored preserved
    expect(Settings.i.radius, equals(12.0)); // Legacy stored preserved
    expect(Settings.i.accent, equals(const Color(0xFFFF5A1F))); // Legacy stored preserved
    expect(Settings.i.uiFont, equals('monospace')); // Legacy stored preserved
  });

  testWidgets('Inter and Literata bundled fonts resolve and layout without runtime fetching', (tester) async {
    final originalFetching = GoogleFonts.config.allowRuntimeFetching;
    GoogleFonts.config.allowRuntimeFetching = false;
    addTearDown(() => GoogleFonts.config.allowRuntimeFetching = originalFetching);

    // 1. Verify AssetManifest contains bundled fonts
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets();
    expect(assets, contains('assets/fonts/Inter-Regular.ttf'));
    expect(assets, contains('assets/fonts/Inter-Medium.ttf'));
    expect(assets, contains('assets/fonts/Inter-SemiBold.ttf'));
    expect(assets, contains('assets/fonts/Inter-Bold.ttf'));
    expect(assets, contains('assets/fonts/Literata-Regular.ttf'));
    expect(assets, contains('assets/fonts/Literata-Medium.ttf'));
    expect(assets, contains('assets/fonts/Literata-SemiBold.ttf'));
    expect(assets, contains('assets/fonts/Literata-Bold.ttf'));

    // 2. Load bundled fonts through FontLoader into test environment
    final interLoader = FontLoader('Inter');
    interLoader.addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'));
    await interLoader.load();

    final literataLoader = FontLoader('Literata');
    literataLoader.addFont(rootBundle.load('assets/fonts/Literata-Regular.ttf'));
    await literataLoader.load();

    // 3. Resolve styles through real mechanism the app uses (AppType)
    final interStyle = AppType.headline();
    final literataStyle = AppType.reading();
    expect(interStyle.fontFamily, contains('Inter'));
    expect(literataStyle.fontFamily, contains('Literata'));

    // 4. Measure layout with TextPainter to assert non-fallback layout metric difference
    final interPainter = TextPainter(
      text: TextSpan(text: 'BookTok UI Typography', style: interStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    expect(interPainter.width, greaterThan(0));
    expect(interPainter.height, greaterThan(0));

    final literataPainter = TextPainter(
      text: TextSpan(text: 'BookTok UI Typography', style: literataStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    expect(literataPainter.width, greaterThan(0));
    expect(literataPainter.height, greaterThan(0));

    // Assert layout metric difference between Inter and Literata
    expect(interPainter.width, isNot(equals(literataPainter.width)));

    // 5. Render via pumpWidget with allowRuntimeFetching=false to ensure no exception is thrown
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              Text('Headline Inter', style: interStyle),
              Text('Reading Literata', style: literataStyle),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Headline Inter'), findsOneWidget);
    expect(find.text('Reading Literata'), findsOneWidget);
  });
}
