import 'dart:io';

import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/widgets/book_info_widgets.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget app(Widget child, {double scale = 1}) => MaterialApp(
    theme: buildTheme(Brightness.dark, Settings.i),
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );

  testWidgets('book actions expose one label and an actionable tap to TalkBack', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(app(BookActionBar(
      primaryLabel: 'Read now',
      onPrimaryTap: () => taps++,
      onAskAiTap: () => taps++,
      onNotesTap: () => taps++,
      onMoreTap: () => taps++,
    )));
    for (final label in ['Read now', 'Ask AI', 'Notes', 'More options']) {
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.tap);
    }
    expect(taps, 4);
    handle.dispose();
  });

  testWidgets('long book primary label stays readable on a narrow phone at 2x', (tester) async {
    tester.view..physicalSize = const Size(320, 720)..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(BookActionBar(
      primaryLabel: 'Resume · 100%',
      onPrimaryTap: () {}, onAskAiTap: () {}, onNotesTap: () {}, onMoreTap: () {},
    ), scale: 2));
    final label = tester.widget<Text>(find.text('Resume · 100%'));
    expect(label.maxLines, isNull, reason: 'Primary action must wrap instead of truncating');
    expect(tester.takeException(), isNull);
  });

  testWidgets('local cover backdrop loads a file image', (tester) async {
    await tester.pumpWidget(app(const BookHeroArtwork(
      title: 'Local book', author: 'Author', coverPath: '/missing/local-cover.png',
    )));
    final images = tester.widgetList<Image>(find.byType(Image));
    expect(images.any((image) => image.image is FileImage &&
      (image.image as FileImage).file.path == File('/missing/local-cover.png').path), isTrue);
  });

  testWidgets('backdrop button keeps its accessible tap action', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(app(BookGlassIconButton(
      icon: LucideIcons.arrowLeft, tooltip: 'Back', onTap: () => taps++,
    )));
    final node = tester.getSemantics(find.bySemanticsLabel('Back'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.tap);
    expect(taps, 1);
    handle.dispose();
  });
}
