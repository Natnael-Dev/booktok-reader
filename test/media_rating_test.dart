import 'package:booktok/screens/media_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  testWidgets('share-card ratings visibly distinguish one and five stars', (tester) async {
    Future<List<Color?>> render(int rating) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: MediaRatingStars(
        rating: rating, size: 24, color: const Color(0xFF5B8DFF)))));
      expect(find.bySemanticsLabel('$rating out of 5 stars'), findsOneWidget);
      return tester.widgetList<Icon>(find.byIcon(LucideIcons.star)).map((icon) => icon.color).toList();
    }
    final one = await render(1);
    final five = await render(5);
    expect(one.length, 5);
    expect(one.where((color) => color == one.first).length, 1);
    expect(five.toSet().length, 1);
    expect(one, isNot(five));
  });
}
