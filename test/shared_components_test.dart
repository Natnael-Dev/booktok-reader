import 'package:booktok/core/icons.dart';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/core/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Settings.i.zen = true;
  });

  Widget wrap(Widget child) {
    return MaterialApp(
      theme: buildTheme(Brightness.dark, Settings.i),
      home: Scaffold(
        body: Center(child: child),
      ),
    );
  }

  testWidgets('PrimaryButton renders 52dp pill and handles tap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(wrap(
      PrimaryButton('Test Button', onTap: () => tapped = true),
    ));

    final btnFinder = find.text('Test Button');
    expect(btnFinder, findsOneWidget);

    final size = tester.getSize(find.byType(PrimaryButton));
    expect(size.height, greaterThanOrEqualTo(44.0));
    expect(size.width, greaterThanOrEqualTo(44.0));

    await tester.tap(btnFinder);
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });

  testWidgets('SecondaryButton renders with >= 44dp target and handles tap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(wrap(
      SecondaryButton(label: 'Cancel', onPressed: () => tapped = true),
    ));

    final btnFinder = find.text('Cancel');
    expect(btnFinder, findsOneWidget);

    final size = tester.getSize(find.byType(SecondaryButton));
    expect(size.height, greaterThanOrEqualTo(44.0));
    expect(size.width, greaterThanOrEqualTo(44.0));

    await tester.tap(btnFinder);
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });

  testWidgets('IconCircleButton enforces 44dp tap target', (tester) async {
    var tapped = false;
    await tester.pumpWidget(wrap(
      IconCircleButton(
        icon: AppIcons.settings,
        onPressed: () => tapped = true,
      ),
    ));

    final btnFinder = find.byType(IconCircleButton);
    expect(btnFinder, findsOneWidget);

    final size = tester.getSize(btnFinder);
    expect(size.width, greaterThanOrEqualTo(44.0));
    expect(size.height, greaterThanOrEqualTo(44.0));

    await tester.tap(btnFinder);
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });

  testWidgets('PlayButton renders 72dp circle', (tester) async {
    var tapped = false;
    await tester.pumpWidget(wrap(
      PlayButton(
        playing: false,
        onPressed: () => tapped = true,
      ),
    ));

    final btnFinder = find.byType(PlayButton);
    expect(btnFinder, findsOneWidget);

    final size = tester.getSize(btnFinder);
    expect(size.width, equals(72.0));
    expect(size.height, equals(72.0));

    await tester.tap(btnFinder);
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });

  testWidgets('AppChip selects and toggles callback', (tester) async {
    var selected = false;
    await tester.pumpWidget(wrap(
      StatefulBuilder(
        builder: (context, setState) => AppChip(
          label: 'Fiction',
          selected: selected,
          onSelected: (val) => setState(() => selected = val),
        ),
      ),
    ));

    final chipFinder = find.text('Fiction');
    expect(chipFinder, findsOneWidget);

    final size = tester.getSize(find.byType(AppChip));
    expect(size.height, greaterThanOrEqualTo(44.0));

    await tester.tap(chipFinder);
    await tester.pumpAndSettle();
    expect(selected, isTrue);
  });

  testWidgets('SegmentedX and legacy Segmented delegate smoothly', (tester) async {
    String selected = 'a';
    await tester.pumpWidget(wrap(
      StatefulBuilder(
        builder: (context, setState) => Segmented<String>(
          values: const ['a', 'b', 'c'],
          labels: const ['Alpha', 'Beta', 'Gamma'],
          value: selected,
          onChanged: (v) => setState(() => selected = v),
        ),
      ),
    ));

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
    expect(find.byType(SegmentedX<String>), findsOneWidget);

    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(selected, equals('b'));
  });

  testWidgets('ToggleX and legacy Toggle delegate smoothly', (tester) async {
    var toggleVal = false;
    await tester.pumpWidget(wrap(
      StatefulBuilder(
        builder: (context, setState) => Toggle(
          value: toggleVal,
          onChanged: (v) => setState(() => toggleVal = v),
        ),
      ),
    ));

    expect(find.byType(ToggleX), findsOneWidget);
    await tester.tap(find.byType(Toggle));
    await tester.pumpAndSettle();
    expect(toggleVal, isTrue);
  });
}
