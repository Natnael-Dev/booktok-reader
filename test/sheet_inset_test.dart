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
  });

  testWidgets('showSheet pads for system navigation and expands for keyboard insets', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.reset());

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark, Settings.i),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  showSheet(
                    context,
                    builder: (ctx) => const Padding(
                      padding: EdgeInsets.all(16),
                      child: TextField(key: Key('sheet_input')),
                    ),
                  );
                },
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        ),
      ),
    );

    // Tap button to open sheet
    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sheet_input')), findsOneWidget);

    // Simulate 3-button navigation / gesture bar viewPadding = 48, keyboard viewInsets = 0
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    tester.view.viewInsets = const FakeViewPadding(bottom: 0);
    await tester.pumpAndSettle();

    // Verify padding is at least 48
    var paddingWidget = tester.widget<Padding>(find.byKey(const Key('sheet_padding')));
    expect((paddingWidget.padding as EdgeInsets).bottom, 48.0);

    // Now simulate virtual keyboard opening (viewInsets.bottom = 320)
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();

    paddingWidget = tester.widget<Padding>(find.byKey(const Key('sheet_padding')));
    expect((paddingWidget.padding as EdgeInsets).bottom, 320.0);
  });
}
