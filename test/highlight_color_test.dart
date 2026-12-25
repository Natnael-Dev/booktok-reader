import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:booktok/core/ui.dart';

void main() {
  group('Highlight Colors Palettes and Migration', () {
    test('approvedHighlightColors has exactly 5 canonical colors per Design System', () {
      expect(approvedHighlightColors.length, 5);
      expect(approvedHighlightColors[0], const Color(0xFFFFD60A)); // Yellow
      expect(approvedHighlightColors[1], const Color(0xFF30D158)); // Green
      expect(approvedHighlightColors[2], const Color(0xFF64A8FF)); // Blue
      expect(approvedHighlightColors[3], const Color(0xFFFF6FA8)); // Pink
      expect(approvedHighlightColors[4], const Color(0xFFBF8CFF)); // Purple
    });

    test('highlightColor remaps legacy orange (index 1) to approved yellow', () {
      final color = highlightColor(1);
      expect(color, const Color(0xFFFFD60A));
      expect(color, isNot(const Color(0xFFFF8A65))); // NEVER legacy orange
    });

    test('highlightColor maps legacy green, blue, purple, pink, cyan correctly', () {
      expect(highlightColor(0), const Color(0xFFFFD60A));
      expect(highlightColor(2), const Color(0xFF30D158));
      expect(highlightColor(3), const Color(0xFF64A8FF));
      expect(highlightColor(4), const Color(0xFFBF8CFF));
      expect(highlightColor(5), const Color(0xFFFF6FA8));
      expect(highlightColor(6), const Color(0xFF64A8FF));
    });

    test('highlightColor handles out of range and negative indices safely', () {
      expect(approvedHighlightColors.contains(highlightColor(-1)), isTrue);
      expect(approvedHighlightColors.contains(highlightColor(999)), isTrue);
    });
  });
}
