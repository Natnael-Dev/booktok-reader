import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lucide_icons_flutter/lucide_icons_600.dart';
export 'package:lucide_icons_flutter/lucide_icons_600.dart';

/// Semantic icon mapping for BookTok using Lucide outline icons.
class AppIcons {
  const AppIcons._();

  // Navigation (Regular 400)
  static const IconData home = LucideIcons.house;
  static const IconData library = LucideIcons.library;
  static const IconData audio = LucideIcons.headphones;
  static const IconData podcasts = LucideIcons.podcast;
  static const IconData settings = LucideIcons.slidersHorizontal;

  // Navigation Active (Stroke 600)
  static const IconData homeActive = LucideIcons600.house;
  static const IconData libraryActive = LucideIcons600.library;
  static const IconData audioActive = LucideIcons600.headphones;
  static const IconData podcastsActive = LucideIcons600.podcast;
  static const IconData settingsActive = LucideIcons600.slidersHorizontal;

  // Playback & Media
  static const IconData play = LucideIcons.play;
  static const IconData pause = LucideIcons.pause;
  static const IconData rewind = LucideIcons.rotateCcw;
  static const IconData forward = LucideIcons.rotateCw;
  static const IconData timer = LucideIcons.timer;
  static const IconData volume = LucideIcons.volume2;
  static const IconData volumeMute = LucideIcons.volumeX;
  static const IconData sliders = LucideIcons.slidersHorizontal;

  // Actions & Navigation Controls
  static const IconData search = LucideIcons.search;
  static const IconData plus = LucideIcons.plus;
  static const IconData close = LucideIcons.x;
  static const IconData check = LucideIcons.check;
  static const IconData back = LucideIcons.chevronLeft;
  static const IconData chevronRight = LucideIcons.chevronRight;
  static const IconData chevronDown = LucideIcons.chevronDown;
  static const IconData chevronUp = LucideIcons.chevronUp;
  static const IconData more = LucideIcons.moreVertical;
  static const IconData edit = LucideIcons.pencil;
  static const IconData delete = LucideIcons.trash2;
  static const IconData share = LucideIcons.share2;
  static const IconData filter = LucideIcons.filter;
  static const IconData sort = LucideIcons.arrowUpDown;
  static const IconData download = LucideIcons.download;

  // Content & Features
  static const IconData bookmark = LucideIcons.bookmark;
  static const IconData sparkles = LucideIcons.sparkles;
  static const IconData bookOpen = LucideIcons.bookOpen;
  static const IconData clock = LucideIcons.clock;
  static const IconData folder = LucideIcons.folder;
  static const IconData list = LucideIcons.list;
  static const IconData grid = LucideIcons.layoutGrid;
  static const IconData sun = LucideIcons.sun;
  static const IconData moon = LucideIcons.moon;
}
