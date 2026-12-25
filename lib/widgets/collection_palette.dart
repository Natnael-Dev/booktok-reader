import 'package:material_ui/material_ui.dart';

/// 8 muted collection colors for BookTok collections.
class CollectionPalette {
  static const List<Color> colors = [
    Color(0xFF5B8DFF), // Blue
    Color(0xFF30D158), // Green
    Color(0xFFBF5AF2), // Purple
    Color(0xFF64D2FF), // Sky
    Color(0xFFFFD60A), // Yellow
    Color(0xFFFF375F), // Coral
    Color(0xFFAC8E68), // Sand
    Color(0xFF8E8E93), // Slate
  ];

  /// Default collection color fallback (Blue, replacing legacy orange).
  static const Color defaultColor = Color(0xFF5B8DFF);

  /// Gold accent for Favourites smart collection.
  static const Color starGold = Color(0xFFFFD60A);

  /// Neutral gray for unfiled items.
  static const Color unfiledGray = Color(0xFF8E8E93);
}
