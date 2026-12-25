import 'package:booktok/core/theme.dart';
import 'package:booktok/core/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class RatingTestWrapper extends StatefulWidget {
  const RatingTestWrapper({super.key, this.initialValue = 3, this.readOnly = false});
  final int initialValue;
  final bool readOnly;

  @override
  State<RatingTestWrapper> createState() => _RatingTestWrapperState();
}

class _RatingTestWrapperState extends State<RatingTestWrapper> {
  late int val;
  @override
  void initState() {
    super.initState();
    val = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Rating: $val'),
        RatingBar(
          value: val,
          readOnly: widget.readOnly,
          onChanged: (v) => setState(() => val = v),
        ),
      ],
    );
  }
}

void main() {
  Widget testHarness(Widget child) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(
        extensions: const [Tokens()],
      ),
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('RatingBar renders 5 Lucide stars and handles tap updates', (tester) async {
    await tester.pumpWidget(testHarness(const RatingTestWrapper(initialValue: 3)));

    expect(find.byIcon(LucideIcons.star), findsNWidgets(5));
    expect(find.text('Rating: 3'), findsOneWidget);

    // Tap 5th star
    await tester.tap(find.byIcon(LucideIcons.star).last);
    await tester.pump();
    expect(find.text('Rating: 5'), findsOneWidget);

    // Tap 5th star again to clear
    await tester.tap(find.byIcon(LucideIcons.star).last);
    await tester.pump();
    expect(find.text('Rating: 0'), findsOneWidget);
  });

  testWidgets('RatingBar readOnly ignores tap', (tester) async {
    await tester.pumpWidget(testHarness(const RatingTestWrapper(initialValue: 4, readOnly: true)));

    await tester.tap(find.byIcon(LucideIcons.star).first);
    await tester.pump();
    expect(find.text('Rating: 4'), findsOneWidget);
  });
}
