import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/core/ui.dart';
import 'package:booktok/screens/listen_sheet.dart';
import 'package:booktok/screens/quote_card.dart';
import 'package:booktok/screens/reader/reader_sheets.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  group('Reader Sheets Core Contracts', () {
    testWidgets('Type fonts stay readable at phone width and large text', (tester) async {
      tester.view..physicalSize = const Size(360, 800)..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(wrap(MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: const SingleChildScrollView(child: Padding(
          padding: EdgeInsets.all(20), child: TypeControls(),
        )),
      )));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    test('mapLegacyHighlightColor maps legacy 0..6 safely without crash or orange', () {
      for (int i = 0; i <= 6; i++) {
        final color = mapLegacyHighlightColor(i);
        expect(color, isNotNull);
        expect(approvedHighlightColors.contains(color), isTrue);
        // Orange hex must not be returned
        expect(color.toARGB32() != 0xFFFF5A1F, isTrue);
        expect(color.toARGB32() != 0xFFFF8A65, isTrue);
      }
    });

    test('TypePreset tokens match canonical scale', () {
      expect(TypePreset.compact.fontSize, 16.0);
      expect(TypePreset.comfortable.fontSize, 18.0);
      expect(TypePreset.comfortable.lineHeight, 1.6);
      expect(TypePreset.relaxed.fontSize, 20.0);
      expect(TypePreset.all.length, 3);
    });

    test('cardStyles consolidates to three presets with zero orange', () {
      expect(cardStyles.length, 3);
      final names = cardStyles.map((s) => s.name).toList();
      expect(names, containsAll(['Noir', 'Paper', 'Cover']));
      expect(names.contains('Signal'), isFalse);

      for (final style in cardStyles) {
        expect(style.bg.toARGB32() != 0xFFFF5A1F, isTrue);
        expect(style.fg.toARGB32() != 0xFFFF5A1F, isTrue);
      }
    });

    test('Settings.surfaceFor maps amber and phosphor to graphite at read time', () {
      final s = Settings.i;
      s.night = true;
      s.nightFollowsSystem = false;

      s.nightSurface = 'amber';
      expect(s.surfaceFor(true).id, 'graphite');

      s.nightSurface = 'phosphor';
      expect(s.surfaceFor(true).id, 'graphite');

      s.nightSurface = 'oled';
      expect(s.surfaceFor(true).id, 'oled');

      s.nightSurface = 'graphite';
      expect(s.surfaceFor(true).id, 'graphite');
    });

    testWidgets('TypeControls applies the Airy density and tapping a font tile', (tester) async {
      final s = Settings.i;
      s.fontSize = 18.0;

      await tester.pumpWidget(
        wrap(
          const SingleChildScrollView(child: TypeControls()),
        ),
      );
      await tester.pumpAndSettle();

      final airyFinder = find.text('Airy');
      expect(airyFinder, findsOneWidget);
      await tester.tap(airyFinder);
      await tester.pumpAndSettle();

      expect(s.lineHeight, 1.8);
      expect(s.paragraphSpacing, 1.2);
      expect(s.margin, 32.0);
      expect(readerDensityIndex(s), 2);

      await tester.tap(find.text('A').last);
      await tester.pumpAndSettle();
      expect(s.fontSize, 19.0);

      await tester.tap(find.text('Crimson Pro'));
      await tester.pumpAndSettle();
      expect(s.fontFamily, 'Crimson Pro');
    });

    test('density presets write and read back as one preset, and custom values match none', () {
      final s = Settings.i;
      applyReaderDensity(s, 0);
      expect(readerDensityIndex(s), 0);
      applyReaderDensity(s, 1);
      expect(readerDensityIndex(s), 1);
      expect(s.lineHeight, 1.6, reason: 'Comfortable keeps today\'s default leading');
      expect(s.margin, 24.0);

      s.lineHeight = 1.73;
      expect(readerDensityIndex(s), -1);
    });

    test('surface tiles route light and dark surfaces to the right slot and turn Auto off', () {
      final s = Settings.i;
      s.nightFollowsSystem = true;

      applyReaderSurface(s, surfaces.firstWhere((x) => x.id == 'sepia'));
      expect(s.daySurface, 'sepia');
      expect(s.night, isFalse);
      expect(s.nightFollowsSystem, isFalse);
      expect(s.surfaceFor(true).id, 'sepia');

      applyReaderSurface(s, surfaces.firstWhere((x) => x.id == 'oled'));
      expect(s.nightSurface, 'oled');
      expect(s.night, isTrue);
      expect(s.surfaceFor(false).id, 'oled');

      applyReaderSurface(s, surfaces.firstWhere((x) => x.id == 'graphite'));
      expect(s.nightSurface, 'graphite');
      expect(s.surfaceFor(false).id, 'graphite');
    });

    test('cleanDictionaryText drops CSS and wiki markup and keeps the sentence', () {
      expect(cleanDictionaryText('.mw-parser-output .defdate{font-size:smaller}'), '');
      expect(cleanDictionaryText('A tree. .mw-parser-output .defdate{font-size:smaller} Used in &quot;x&quot;'), 'A tree. Used in "x"');
      expect(cleanDictionaryText('<style>.a{b:c}</style><p>Hello <b>world</b></p>'), 'Hello world');
      expect(cleanDictionaryText('[[tree]] &amp; bark'), 'tree & bark');
    });

    test('voiceLanguageLabel reads locale codes as names and keeps unknown codes readable', () {
      expect(voiceLanguageLabel('en-US'), 'English (US)');
      expect(voiceLanguageLabel('en_GB'), 'English (UK)');
      expect(voiceLanguageLabel('am-ET'), 'Amharic (Ethiopia)');
      expect(voiceLanguageLabel('xx-YY'), 'XX (YY)');
      expect(voiceLanguageLabel('sv'), 'SV');
      expect(voiceLanguageLabel(null), 'Other');
    });
  });
}
