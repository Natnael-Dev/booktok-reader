import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Settings audit: every getter in lib/core/settings.dart maps to a
/// Settings row, a feature screen that already owns it, or an explicit
/// intentional removal. A new getter without a row fails this test.
const Map<String, String> _audit = {
  // Profile and state
  'userName': 'Settings > profile card (Home greeting uses it too)',
  'onboarded': 'internal: welcome flow state',
  'hasSeenWelcome': 'internal: alias of onboarded',
  'lastGoalCelebratedDay': 'internal: goal celebration state',
  'pendingDownloads': 'internal: download queue (Downloads service)',

  // Removed from the UI on purpose
  'zen': 'removed on purpose: Industrial/Zen picker',
  'mono': 'removed on purpose: mono toggle',
  'accent': 'removed on purpose: accent pickers',
  'radius': 'removed on purpose: radius control',
  'uiFont': 'removed on purpose: UI font picker',
  'dotGrid': 'removed on purpose: dot grid toggle',
  // buildTheme ignores brightness, so a picker would do nothing
  'themeMode': 'removed: Theme picker had no effect',

  // Reading
  'haptics': 'Settings > Reading > Appearance',
  'fontFamily': 'Settings > Reading > Type',
  'fontSize': 'Settings > Reading > Type',
  'lineHeight': 'Settings > Reading > Type',
  'paragraphSpacing': 'Settings > Reading > Type',
  'letterSpacing': 'Settings > Reading > Type',
  'fontWeight': 'Settings > Reading > Type',
  'margin': 'Settings > Reading > Type',
  'justify': 'Settings > Reading > Type',
  'indentParagraphs': 'Settings > Reading > Type',
  'showImages': 'Settings > Reading > Type',
  'daySurface': 'Settings > Reading > Appearance (Light & surface)',
  'nightSurface': 'Settings > Reading > Appearance (Light & surface)',
  'night': 'Settings > Reading > Appearance (Light & surface)',
  'nightFollowsSystem': 'Settings > Reading > Appearance (Light & surface)',
  'customBg': 'Settings > Reading > Appearance (Light & surface)',
  'customFg': 'Settings > Reading > Appearance (Light & surface)',
  'warmth': 'Settings > Reading > Appearance (Light & surface)',
  'dim': 'Settings > Reading > Appearance (Light & surface)',
  'showProgressOnCovers': 'Settings > Reading > Progress on covers (restored)',
  'keepAwake': 'Settings > Reading > Motion & gestures',
  'immersive': 'Settings > Reading > Motion & gestures',
  'autoScrollSpeed': 'Settings > Reading > Motion & gestures',
  'autoScrollPauseOnTouch': 'Settings > Reading > Motion & gestures',
  'tapZones': 'Settings > Reading > Motion & gestures',
  'volumePaging': 'Settings > Reading > Motion & gestures',
  'volumePagingSwapped': 'Settings > Reading > Motion & gestures',
  'showReaderHud': 'Settings > Reading > Motion & gestures',
  'showClock': 'Settings > Reading > Motion & gestures',
  'brightnessEdge': 'Settings > Reading > Motion & gestures > Advanced',
  'fontSizeEdge': 'Settings > Reading > Motion & gestures > Advanced',
  'swipeWords': 'Settings > Reading > Motion & gestures > Advanced',
  'swipeFit': 'Settings > Reading > Motion & gestures > Advanced',
  'swipeFontScale': 'Settings > Reading > Motion & gestures > Advanced',
  'swipeHorizontal': 'Settings > Reading > Motion & gestures > Advanced',
  'swipeAuto': 'Settings > Reading > Motion & gestures > Advanced',
  'swipeWpm': 'Settings > Reading > Motion & gestures > Advanced',
  'pdfOriginal': 'Reader (existing control, unchanged)',

  // Listening
  'openPlayerOnPlay': 'Settings > Listening > Playback',
  'ttsRate': 'Settings > Listening > Read-aloud voices',
  'ttsPitch': 'Settings > Listening > Read-aloud voices',
  'ttsEngine': 'Settings > Listening > Read-aloud voices',
  'elevenModel': 'Settings > Listening > Read-aloud voices',
  'podcastAlerts': 'Settings > Listening > New-episode alerts',
  'podcastCheckHours': 'Settings > Listening > New-episode alerts',

  // Library
  'libraryGrid': 'Settings > Library > Library layout',
  'librarySort': 'Settings > Library > Library layout',
  'gridColumns': 'not exposed (no control); stays hidden',
  'folderGrid': 'not exposed (no control); stays hidden',
  'autoFetchMetadata': 'Settings > Library > Auto-fetch metadata (restored)',
  'widgetPreset': 'Home-screen widgets designer (Settings > Goals & widgets)',

  // Goals
  'dailyGoalMinutes': 'Settings > profile editor and Goals & widgets > Goals',
  'yearlyGoalBooks': 'Settings > Goals & widgets > Goals',
  'yearlyGoalAudiobooks': 'Settings > Goals & widgets > Goals',
  'weeklyGoalEpisodes': 'Settings > Goals & widgets > Goals',

  // AI
  'aiModel': 'Settings > AI > AI assistant & keys > Model',
  'aiLevel': 'Settings > AI > AI assistant & keys',
  'aiLanguage': 'Settings > AI > AI assistant & keys',
  'aiSpoilerGuard': 'Settings > AI > AI assistant & keys',

  // Sharing and discovery (their own screens, unchanged)
  'cardBg': 'quote and media share cards (unchanged)',
  'quoteStyle': 'quote share card (unchanged)',
  'quoteBrand': 'quote and media share cards (unchanged)',
  'fypTopics': 'Podcasts > Tune your feed (unchanged)',
};

void main() {
  test('every settings getter has an audit row, and no row is stale', () {
    final source = File('lib/core/settings.dart').readAsStringSync();
    final getters = RegExp(r'^\s+[A-Za-z<>?]+ get ([A-Za-z]+)', multiLine: true)
        .allMatches(source)
        .map((m) => m.group(1)!)
        .toSet();

    expect(getters.length, equals(_audit.length));
    expect(_audit.keys.toSet(), equals(getters));
  });

  test('removed settings are only the listed ones', () {
    final removed = _audit.entries
        .where((e) => e.value.startsWith('removed'))
        .map((e) => e.key)
        .toSet();
    expect(
      removed,
      equals({'zen', 'mono', 'accent', 'radius', 'uiFont', 'dotGrid', 'themeMode'}),
    );
  });
}
