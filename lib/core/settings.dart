import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/audio.dart';
import '../services/library.dart';
import '../services/podcasts.dart';

/// A reader surface: page colour + ink colour.
class Surface {
  const Surface(this.id, this.name, this.bg, this.fg, {this.dark = false});

  final String id;
  final String name;
  final Color bg;
  final Color fg;
  final bool dark;
}

const surfaces = <Surface>[
  Surface('paper', 'Paper', Color(0xFFF2EFE8), Color(0xFF1C1B19)),
  Surface('white', 'White', Color(0xFFFFFFFF), Color(0xFF111111)),
  Surface('sepia', 'Sepia', Color(0xFFF1E4C9), Color(0xFF47392A)),
  Surface('fog', 'Fog', Color(0xFFE3E5E2), Color(0xFF222624)),
  Surface('sage', 'Sage', Color(0xFFDCE3D5), Color(0xFF26301F)),
  Surface('concrete', 'Concrete', Color(0xFFBDBCB8), Color(0xFF151515)),
  Surface('graphite', 'Graphite', Color(0xFF2A2B2D), Color(0xFFD9D8D3), dark: true),
  Surface('slate', 'Slate', Color(0xFF1B2128), Color(0xFFC9D1DA), dark: true),
  Surface('amber', 'Amber CRT', Color(0xFF120F08), Color(0xFFE7B867), dark: true),
  Surface('phosphor', 'Phosphor', Color(0xFF07110A), Color(0xFF86E39A), dark: true),
  Surface('oled', 'OLED', Color(0xFF000000), Color(0xFFB8B8B8), dark: true),
];

const accents = <Color>[
  Color(0xFFFF5A1F), // signal orange
  Color(0xFFFFC300), // safety yellow
  Color(0xFF2D6BFF), // klein-ish blue
  Color(0xFF00A86B), // instrument green
  Color(0xFFE5243B), // stop red
  Color(0xFF9B9B93), // aluminium
  Color(0xFF7B61FF), // violet
  Color(0xFF00B3C7), // teal
  Color(0xFFFF4F9A), // magenta
  Color(0xFF8A6A3B), // bronze
  Color(0xFFFFFFFF), // white
];

const accentNames = <int, String>{
  0xFFFF5A1F: 'Signal orange',
  0xFFFFC300: 'Safety yellow',
  0xFF2D6BFF: 'Klein blue',
  0xFF00A86B: 'Instrument green',
  0xFFE5243B: 'Stop red',
  0xFF9B9B93: 'Aluminium',
  0xFF7B61FF: 'Violet',
  0xFF00B3C7: 'Teal',
  0xFFFF4F9A: 'Magenta',
  0xFF8A6A3B: 'Bronze',
  0xFFFFFFFF: 'White',
};

const highlightColors = <Color>[
  Color(0xFFFFD54A),
  Color(0xFFFF8A65),
  Color(0xFF7FD1AE),
  Color(0xFF7FB2FF),
  Color(0xFFD59BFF),
  Color(0xFFFF8FC0),
  Color(0xFF5FD3E0),
];

const readerFonts = <String>[
  'Literata',
  'Source Serif 4',
  'EB Garamond',
  'Crimson Pro',
  'Newsreader',
  'IBM Plex Serif',
  'Inter',
  'IBM Plex Sans',
  'Space Grotesk',
  'Atkinson Hyperlegible',
  'JetBrains Mono',
  'IBM Plex Mono',
];

const uiFonts = <String>['Space Grotesk', 'Inter', 'IBM Plex Sans', 'Archivo', 'JetBrains Mono'];

enum EdgeSide { left, right, both, off }

class Settings extends ChangeNotifier {
  Settings._();
  static final Settings i = Settings._();

  late SharedPreferences _prefs;
  final Map<String, dynamic> _v = {};
  bool _hadExistingSettingsOnLoad = false;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs.getString('settings');
    if (raw != null) {
      _hadExistingSettingsOnLoad = true;
      _v.addAll(jsonDecode(raw));
    }
  }

  T _get<T>(String k, T d) {
    final v = _v[k];
    if (v == null) return d;
    if (T == double && v is int) return v.toDouble() as T;
    return v is T ? v : d;
  }

  void set(String k, Object? v) {
    _v[k] = v;
    _prefs.setString('settings', jsonEncode(_v));
    notifyListeners();
  }

  /// Every setting, for backups.
  Map<String, dynamic> exportJson() => Map<String, dynamic>.from(_v);

  /// Known setting keys and their expected runtime types derived from current getters.
  static const Map<String, Type> knownKeyTypes = {
    'userName': String,
    'onboarded': bool,
    'hasSeenWelcome': bool,
    'zen': bool,
    'mono': bool,
    'themeMode': int,
    'accent': int,
    'radius': double,
    'uiFont': String,
    'dotGrid': bool,
    'haptics': bool,
    'libraryGrid': bool,
    'gridColumns': int,
    'librarySort': String,
    'showProgressOnCovers': bool,
    'autoFetchMetadata': bool,
    'dailyGoalMinutes': int,
    'yearlyGoalBooks': int,
    'yearlyGoalAudiobooks': int,
    'weeklyGoalEpisodes': int,
    'widgetPreset': String,
    'pendingDownloads': List,
    'folderGrid': bool,
    'podcastAlerts': bool,
    'podcastCheckHours': int,
    'fontFamily': String,
    'fontSize': double,
    'lineHeight': double,
    'paragraphSpacing': double,
    'letterSpacing': double,
    'fontWeight': int,
    'margin': double,
    'justify': bool,
    'indent': bool,
    'showImages': bool,
    'daySurface': String,
    'nightSurface': String,
    'night': bool,
    'nightFollowsSystem': bool,
    'customBg': int,
    'customFg': int,
    'warmth': double,
    'dim': double,
    'brightnessEdge': int,
    'fontSizeEdge': int,
    'keepAwake': bool,
    'immersive': bool,
    'autoScrollSpeed': double,
    'autoScrollPauseOnTouch': bool,
    'tapZones': bool,
    'volumePaging': bool,
    'volumePagingSwapped': bool,
    'showReaderHud': bool,
    'showClock': bool,
    'lastGoalCelebratedDay': String,
    'swipeWords': int,
    'swipeFit': bool,
    'swipeFontScale': double,
    'swipeHorizontal': bool,
    'swipeAuto': bool,
    'swipeWpm': int,
    'openPlayerOnPlay': bool,
    'ttsRate': double,
    'ttsPitch': double,
    'ttsEngine': String,
    'elevenModel': String,
    'pdfOriginal': bool,
    'aiModel': String,
    'aiLevel': String,
    'aiLanguage': String,
    'aiSpoilerGuard': bool,
    'cardBg': int,
    'quoteStyle': int,
    'quoteBrand': bool,
    'fypTopics': List,
  };

  static bool isKnownKey(String key) {
    if (knownKeyTypes.containsKey(key)) return true;
    if (key.startsWith('ttsVoice.') || key.startsWith('ttsVoiceName.') || key.startsWith('ttsVoiceLang.')) {
      return true;
    }
    if (key.startsWith('widget.')) {
      return true;
    }
    return false;
  }

  static Type? expectedTypeForKey(String key) {
    final type = knownKeyTypes[key];
    if (type != null) return type;
    if (key.startsWith('ttsVoice.') || key.startsWith('ttsVoiceName.') || key.startsWith('ttsVoiceLang.')) {
      return String;
    }
    if (key.startsWith('widget.')) {
      return Map;
    }
    return null;
  }

  /// Applies settings from a backup over the current ones, enforcing known-key and type allowlists.
  /// Unknown or mismatched keys are ignored and counted. Returns the count of ignored keys.
  int importJson(Map<String, dynamic> j) {
    int ignored = 0;
    for (final entry in j.entries) {
      final k = entry.key;
      final v = entry.value;

      if (!isKnownKey(k)) {
        ignored++;
        continue;
      }

      final expected = expectedTypeForKey(k);
      if (expected == null || v == null) {
        ignored++;
        continue;
      }

      Object? sanitized;
      if (expected == double) {
        if (v is double) {
          sanitized = v;
        } else if (v is int) {
          sanitized = v.toDouble();
        } else {
          ignored++;
          continue;
        }
      } else if (expected == int) {
        if (v is int) {
          // Range check enum index values
          if (k == 'themeMode' && (v < 0 || v >= ThemeMode.values.length)) {
            ignored++;
            continue;
          }
          if ((k == 'brightnessEdge' || k == 'fontSizeEdge') && (v < 0 || v >= EdgeSide.values.length)) {
            ignored++;
            continue;
          }
          sanitized = v;
        } else {
          ignored++;
          continue;
        }
      } else if (expected == bool) {
        if (v is bool) {
          sanitized = v;
        } else {
          ignored++;
          continue;
        }
      } else if (expected == String) {
        if (v is String) {
          sanitized = v;
        } else {
          ignored++;
          continue;
        }
      } else if (expected == List) {
        // Require String list elements to prevent runtime cast errors
        if (v is List && v.every((e) => e is String)) {
          sanitized = v.cast<String>();
        } else {
          ignored++;
          continue;
        }
      } else if (expected == Map) {
        // Accept widget.<kind> configuration maps with type-checked fields
        if (v is Map) {
          final cleanMap = <String, dynamic>{};
          for (final entry in v.entries) {
            final mk = entry.key.toString();
            final mv = entry.value;
            if (mk == 'background' || mk == 'text' || mk == 'accent') {
              if (mv is int) {
                cleanMap[mk] = mv;
              } else {
                ignored++;
              }
            } else if (mk == 'font') {
              if (mv is String) {
                cleanMap[mk] = mv;
              } else {
                ignored++;
              }
            } else if (mk == 'opacity' || mk == 'radius') {
              if (mv is num) {
                cleanMap[mk] = mv;
              } else {
                ignored++;
              }
            } else if (mk == 'showGoal' || mk == 'showWeek' || mk == 'showStreak' || mk == 'showDone' || mk == 'showTitle') {
              if (mv is bool) {
                cleanMap[mk] = mv;
              } else {
                ignored++;
              }
            } else {
              // Unknown field in widget style
              ignored++;
            }
          }
          sanitized = cleanMap;
        } else {
          ignored++;
          continue;
        }
      } else {
        ignored++;
        continue;
      }

      _v[k] = sanitized;
    }
    _prefs.setString('settings', jsonEncode(_v));
    notifyListeners();
    return ignored;
  }

  void reset(Iterable<String> keys) {
    for (final k in keys) {
      _v.remove(k);
    }
    _prefs.setString('settings', jsonEncode(_v));
    notifyListeners();
  }

  // ---------- interface ----------
  /// Optional display name for the user; fallback greeting when empty.
  String get userName => _get('userName', '');
  set userName(String v) => set('userName', v.trim());

  /// Whether the user has completed or skipped the first-launch welcome screen.
  bool get onboarded => _get('onboarded', _get('hasSeenWelcome', false));
  set onboarded(bool v) {
    _v['hasSeenWelcome'] = v;
    set('onboarded', v);
  }

  bool get hasSeenWelcome => onboarded;
  set hasSeenWelcome(bool v) => onboarded = v;

  /// Comprehensive detection heuristic ensuring existing users NEVER see the welcome screen.
  bool isFirstRunNewInstall({
    bool? hasExistingSettings,
    bool? hasBooks,
    bool? hasAudio,
    bool? hasPodcasts,
  }) {
    if (hasSeenWelcome) return false;

    final booksExist = hasBooks ?? Library.i.books.isNotEmpty;
    final audioExists = hasAudio ?? AudioLibrary.i.books.isNotEmpty;
    final podsExist = hasPodcasts ?? Podcasts.i.subscriptions.isNotEmpty;
    bool settingsExist = false;
    if (hasExistingSettings != null) {
      settingsExist = hasExistingSettings;
    } else {
      try {
        settingsExist = _hadExistingSettingsOnLoad || _prefs.getString('settings') != null;
      } catch (_) {
        settingsExist = false;
      }
    }

    if (booksExist || audioExists || podsExist || settingsExist) {
      // Existing user updating the app: silently auto-migrate to onboarded
      hasSeenWelcome = true;
      return false;
    }
    return true;
  }

  /// Formatted greeting respecting time of day and optional [userName].
  String greeting([DateTime? now]) {
    final hour = (now ?? DateTime.now()).hour;
    final timeGreeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final name = userName.trim();
    if (name.isEmpty) return timeGreeting;
    return '$timeGreeting, $name';
  }

  /// Zen: a calm, modern, minimal look for every screen instead of the industrial one.
  bool get zen => true;
  set zen(bool v) => set('zen', v);

  /// Monochrome: no signal colour; accents use the ink colour and covers go grey.
  bool get mono => _get('mono', false);
  set mono(bool v) => set('mono', v);

  /// The accent to draw on a surface whose ink is [fg] (the reader page, for example).
  /// Anything that would vanish against that surface, like white on a light page,
  /// follows the ink instead.
  Color signalOn(Color fg) {
    if (mono) return fg;
    final l = accent.computeLuminance();
    final surfaceIsDark = fg.computeLuminance() > .5;
    return (surfaceIsDark && l < .02) || (!surfaceIsDark && l > .8) ? fg : accent;
  }

  ThemeMode get themeMode => ThemeMode.values[_get('themeMode', 0)];
  set themeMode(ThemeMode m) => set('themeMode', m.index);

  Color get accent => Color(_get('accent', accents.first.toARGB32()));
  set accent(Color c) => set('accent', c.toARGB32());

  double get radius => _get('radius', 2.0);
  set radius(double v) => set('radius', v);

  String get uiFont => _get('uiFont', 'Space Grotesk');
  set uiFont(String v) => set('uiFont', v);

  bool get dotGrid => _get('dotGrid', true);
  set dotGrid(bool v) => set('dotGrid', v);

  bool get haptics => _get('haptics', true);
  set haptics(bool v) => set('haptics', v);

  bool get libraryGrid => _get('libraryGrid', true);
  set libraryGrid(bool v) => set('libraryGrid', v);

  int get gridColumns => _get('gridColumns', 2);
  set gridColumns(int v) => set('gridColumns', v);

  String get librarySort => _get('librarySort', 'recent');
  set librarySort(String v) => set('librarySort', v);

  bool get showProgressOnCovers => _get('showProgressOnCovers', true);
  set showProgressOnCovers(bool v) => set('showProgressOnCovers', v);

  bool get autoFetchMetadata => _get('autoFetchMetadata', true);
  set autoFetchMetadata(bool v) => set('autoFetchMetadata', v);

  int get dailyGoalMinutes => _get('dailyGoalMinutes', 30);
  set dailyGoalMinutes(int v) => set('dailyGoalMinutes', v);

  int get yearlyGoalBooks => _get('yearlyGoalBooks', 24);
  set yearlyGoalBooks(int v) => set('yearlyGoalBooks', v);

  int get yearlyGoalAudiobooks => _get('yearlyGoalAudiobooks', 12);
  set yearlyGoalAudiobooks(int v) => set('yearlyGoalAudiobooks', v);

  int get weeklyGoalEpisodes => _get('weeklyGoalEpisodes', 5);
  set weeklyGoalEpisodes(int v) => set('weeklyGoalEpisodes', v);

  /// Look of one home-screen widget, as saved by the widget customiser.
  Map<String, dynamic> widgetStyle(String kind) => Map<String, dynamic>.from(_get<Map>('widget.$kind', const {}));
  void setWidgetStyle(String kind, Map<String, dynamic> v) => set('widget.$kind', v);
  String get widgetPreset => _get('widgetPreset', 'dark');
  set widgetPreset(String v) => set('widgetPreset', v);

  /// Downloads to resume next launch (see Downloads).
  List<String> get pendingDownloads => _get<List>('pendingDownloads', const []).cast<String>();
  set pendingDownloads(List<String> v) => set('pendingDownloads', v);

  /// Grid or list on the folder pages.
  bool get folderGrid => _get('folderGrid', true);
  set folderGrid(bool v) => set('folderGrid', v);


  // ---------- podcasts ----------
  /// Check for new episodes in the background and send a notification.
  bool get podcastAlerts => _get('podcastAlerts', true);
  set podcastAlerts(bool v) => set('podcastAlerts', v);

  int get podcastCheckHours => _get('podcastCheckHours', 6);
  set podcastCheckHours(int v) => set('podcastCheckHours', v);

  // ---------- reader: type ----------
  String get fontFamily => _get('fontFamily', 'Literata');
  set fontFamily(String v) => set('fontFamily', v);

  double get fontSize => _get('fontSize', 19.0);
  set fontSize(double v) => set('fontSize', v.clamp(11, 40));

  double get lineHeight => _get('lineHeight', 1.6);
  set lineHeight(double v) => set('lineHeight', v);

  double get paragraphSpacing => _get('paragraphSpacing', 0.9);
  set paragraphSpacing(double v) => set('paragraphSpacing', v);

  double get letterSpacing => _get('letterSpacing', 0.0);
  set letterSpacing(double v) => set('letterSpacing', v);

  int get fontWeight => _get('fontWeight', 400);
  set fontWeight(int v) => set('fontWeight', v);

  double get margin => _get('margin', 24.0);
  set margin(double v) => set('margin', v);

  bool get justify => _get('justify', false);
  set justify(bool v) => set('justify', v);

  bool get indentParagraphs => _get('indent', false);
  set indentParagraphs(bool v) => set('indent', v);

  bool get showImages => _get('showImages', true);
  set showImages(bool v) => set('showImages', v);

  // ---------- reader: light ----------
  String get daySurface => _get('daySurface', 'paper');
  set daySurface(String v) => set('daySurface', v);

  String get nightSurface => _get('nightSurface', 'graphite');
  set nightSurface(String v) => set('nightSurface', v);

  bool get night => _get('night', false);
  set night(bool v) => set('night', v);

  bool get nightFollowsSystem => _get('nightFollowsSystem', false);
  set nightFollowsSystem(bool v) => set('nightFollowsSystem', v);

  /// Custom page and ink, used when the surface id is 'custom'.
  Color get customBg => Color(_get('customBg', 0xFFEFE9DD));
  set customBg(Color c) => set('customBg', c.toARGB32());
  Color get customFg => Color(_get('customFg', 0xFF222222));
  set customFg(Color c) => set('customFg', c.toARGB32());

  Surface surfaceFor(bool systemDark) {
    final nightOn = night || (nightFollowsSystem && systemDark);
    var id = nightOn ? nightSurface : daySurface;
    if (id == 'amber' || id == 'phosphor') {
      id = 'graphite';
    }
    if (id == 'custom') {
      return Surface('custom', 'Custom', customBg, customFg, dark: customBg.computeLuminance() < .35);
    }
    return surfaces.firstWhere((s) => s.id == id, orElse: () => surfaces.first);
  }

  /// Warm amber overlay (0..0.6), a blue-light filter.
  double get warmth => _get('warmth', 0.0);
  set warmth(double v) => set('warmth', v);

  /// Extra dimming beyond the system minimum (0..0.8).
  double get dim => _get('dim', 0.0);
  set dim(double v) => set('dim', v);

  EdgeSide get brightnessEdge => EdgeSide.values[_get('brightnessEdge', 0)];
  set brightnessEdge(EdgeSide v) => set('brightnessEdge', v.index);

  EdgeSide get fontSizeEdge => EdgeSide.values[_get('fontSizeEdge', 3)];
  set fontSizeEdge(EdgeSide v) => set('fontSizeEdge', v.index);

  bool get keepAwake => _get('keepAwake', true);
  set keepAwake(bool v) => set('keepAwake', v);

  bool get immersive => _get('immersive', true);
  set immersive(bool v) => set('immersive', v);

  // ---------- reader: motion ----------
  double get autoScrollSpeed => _get('autoScrollSpeed', 40.0); // px/s
  set autoScrollSpeed(double v) => set('autoScrollSpeed', v.clamp(5, 400));

  bool get autoScrollPauseOnTouch => _get('autoScrollPauseOnTouch', true);
  set autoScrollPauseOnTouch(bool v) => set('autoScrollPauseOnTouch', v);

  bool get tapZones => _get('tapZones', true);
  set tapZones(bool v) => set('tapZones', v);

  /// The volume buttons turn pages while reading.
  bool get volumePaging => _get('volumePaging', true);
  set volumePaging(bool v) => set('volumePaging', v);

  /// Volume up goes forward instead of volume down.
  bool get volumePagingSwapped => _get('volumePagingSwapped', false);
  set volumePagingSwapped(bool v) => set('volumePagingSwapped', v);

  bool get showReaderHud => _get('showReaderHud', true);
  set showReaderHud(bool v) => set('showReaderHud', v);

  bool get showClock => _get('showClock', true);
  set showClock(bool v) => set('showClock', v);

  String get lastGoalCelebratedDay => _get('lastGoalCelebratedDay', '');
  set lastGoalCelebratedDay(String v) => set('lastGoalCelebratedDay', v);

  // ---------- swipe (tiktok) mode ----------
  int get swipeWords => _get('swipeWords', 110);
  set swipeWords(int v) => set('swipeWords', v);

  /// Size swipe cards to fill the screen instead of a fixed word count.
  bool get swipeFit => _get('swipeFit', true);
  set swipeFit(bool v) => set('swipeFit', v);

  double get swipeFontScale => _get('swipeFontScale', 1.25);
  set swipeFontScale(double v) => set('swipeFontScale', v);

  bool get swipeHorizontal => _get('swipeHorizontal', false);
  set swipeHorizontal(bool v) => set('swipeHorizontal', v);

  bool get swipeAuto => _get('swipeAuto', false);
  set swipeAuto(bool v) => set('swipeAuto', v);

  /// Words per minute used by swipe auto-advance.
  int get swipeWpm => _get('swipeWpm', 240);
  set swipeWpm(int v) => set('swipeWpm', v);

  // ---------- listen ----------
  /// Starting a podcast episode or a station from its details opens the full player.
  bool get openPlayerOnPlay => _get('openPlayerOnPlay', true);
  set openPlayerOnPlay(bool v) => set('openPlayerOnPlay', v);

  double get ttsRate => _get('ttsRate', 0.5);
  set ttsRate(double v) => set('ttsRate', v);

  double get ttsPitch => _get('ttsPitch', 1.0);
  set ttsPitch(double v) => set('ttsPitch', v);

  /// Who reads aloud: 'device' (default), 'addis' or 'elevenlabs'.
  String get ttsEngine => _get('ttsEngine', 'device');
  set ttsEngine(String v) => set('ttsEngine', v);

  /// The chosen voice per engine: id, display name and language. Empty means the engine's default.
  ({String id, String name, String lang}) ttsVoice(String engine) =>
      (id: _get('ttsVoice.$engine', ''), name: _get('ttsVoiceName.$engine', ''), lang: _get('ttsVoiceLang.$engine', ''));
  void setTtsVoice(String engine, {required String id, required String name, String lang = ''}) {
    _v['ttsVoice.$engine'] = id;
    _v['ttsVoiceName.$engine'] = name;
    set('ttsVoiceLang.$engine', lang);
  }

  /// ElevenLabs speech model.
  String get elevenModel => _get('elevenModel', 'eleven_flash_v2_5');
  set elevenModel(String v) => set('elevenModel', v);

  // ---------- pdf ----------
  bool get pdfOriginal => _get('pdfOriginal', false);
  set pdfOriginal(bool v) => set('pdfOriginal', v);

  // ---------- ai ----------
  String get aiModel => _get('aiModel', 'google:gemini-2.5-flash');
  set aiModel(String v) => set('aiModel', v);

  String get aiLevel => _get('aiLevel', 'clear');
  set aiLevel(String v) => set('aiLevel', v);

  String get aiLanguage => _get('aiLanguage', 'English');
  set aiLanguage(String v) => set('aiLanguage', v);

  bool get aiSpoilerGuard => _get('aiSpoilerGuard', true);
  set aiSpoilerGuard(bool v) => set('aiSpoilerGuard', v);

  // ---------- quote cards ----------
  /// A background of your own for share cards; null uses the card style's.
  Color? get cardBg {
    final v = _get('cardBg', 0);
    return v == 0 ? null : Color(v);
  }

  set cardBg(Color? c) => set('cardBg', c?.toARGB32() ?? 0);

  int get quoteStyle => _get('quoteStyle', 0);
  set quoteStyle(int v) => set('quoteStyle', v);

  /// The "BOOKTOK / KIND" line on share cards.
  bool get quoteBrand => _get('quoteBrand', true);
  set quoteBrand(bool v) => set('quoteBrand', v);

  // ---------- podcasts FYP ----------
  /// Selected topic filters for the on-device podcast recommendation feed.
  List<String> get fypTopics =>
      (_get<List>('fypTopics', const [])).map((e) => e.toString()).toList();
  set fypTopics(List<String> v) => set('fypTopics', v);

  static const readerKeys = [
    'fontFamily', 'fontSize', 'lineHeight', 'paragraphSpacing', 'letterSpacing', 'fontWeight', //
    'margin', 'justify', 'indent', 'showImages',
  ];
}
