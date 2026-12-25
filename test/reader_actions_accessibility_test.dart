import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/screens/reader/block_view.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('reader selection actions can be invoked with accessibility taps', (tester) async {
    final handle = tester.ensureSemantics();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(theme: buildTheme(Brightness.dark, Settings.i),
      home: Scaffold(body: SelectionMenu(anchors: const TextSelectionToolbarAnchors(primaryAnchor: Offset(180, 400)),
        onAction: (_, {int color = 0}) => calls++))));
    final node = tester.getSemantics(find.bySemanticsLabel('Explain'));
    try {
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      expect(calls, 1);
    } finally { handle.dispose(); }
  });
}
