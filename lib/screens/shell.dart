import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/glass.dart';
import '../core/icons.dart';
import '../core/motion.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/audiobook.dart';
import '../models/book.dart';
import '../services/audio.dart';
import '../services/read_aloud.dart';
import 'audiobooks_screen.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'player_screen.dart';
import 'podcasts_view.dart';
import 'reader/reader_screen.dart';
import 'settings_screen.dart';

/// Which tab is showing, so other screens can send you to one.
final shellTab = ValueNotifier<int>(0);

class HomePlaceholderScreen extends StatelessWidget {
  const HomePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Scaffold(
      backgroundColor: t.bg,
      body: Stack(
        children: [
          const AmbientGlow(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Home', style: AppType.display(color: t.textPrimary)),
                  const SizedBox(height: 8),
                  Text('Welcome to BookTok', style: AppType.callout(color: t.textSecondary)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShellClearanceScope extends InheritedWidget {
  const _ShellClearanceScope({
    required this.miniPlayerVisible,
    required this.bottomClearance,
    required super.child,
  });

  final bool miniPlayerVisible;
  final double bottomClearance;

  static _ShellClearanceScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ShellClearanceScope>();

  @override
  bool updateShouldNotify(_ShellClearanceScope oldWidget) =>
      oldWidget.miniPlayerVisible != miniPlayerVisible ||
      oldWidget.bottomClearance != bottomClearance;
}

class Shell extends StatefulWidget {
  const Shell({super.key, this.tabs});

  /// Optional override for root tab bodies (used by tests to verify applied
  /// clearance without mounting full screen services).
  final List<Widget>? tabs;

  static const double navBarHeight = 64.0;
  static const double miniPlayerSlotHeight = 64.0; // 56dp pill + 8dp gap
  static const double breathingGap = 16.0;

  /// Returns true when the given [context] is mounted inside a [Shell].
  static bool hasShellAncestor(BuildContext context) =>
      _ShellClearanceScope.maybeOf(context) != null;

  static bool _isMiniPlayerActive() {
    if (ReadAloud.i.active && ReadAloud.i.book != null) return true;
    return Player.i.book != null;
  }

  /// Total bottom padding so scroll views clear the floating navigation shell
  /// and (when visible) floating mini player, plus max(16, systemInset) and the
  /// 16dp breathing gap.
  static double bottomPadding(BuildContext context, {bool? miniPlayerVisible}) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final effectiveInset = math.max(16.0, bottomInset);
    final showMini = miniPlayerVisible ??
        _ShellClearanceScope.maybeOf(context)?.miniPlayerVisible ??
        _isMiniPlayerActive();
    return navBarHeight +
        (showMini ? miniPlayerSlotHeight : 0.0) +
        effectiveInset +
        breathingGap;
  }

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();
  int get _tab => shellTab.value;
  bool _miniPlayerDismissed = false;
  String? _lastTrackId;
  bool _lastMiniActive = false;

  @override
  void initState() {
    super.initState();
    _lastMiniActive = Shell._isMiniPlayerActive();
    _lastTrackId = _currentTrackId();
    shellTab.addListener(_changed);
    Player.i.addListener(_checkAudioChange);
    ReadAloud.i.addListener(_checkAudioChange);
  }

  @override
  void dispose() {
    shellTab.removeListener(_changed);
    Player.i.removeListener(_checkAudioChange);
    ReadAloud.i.removeListener(_checkAudioChange);
    super.dispose();
  }

  void _changed() => setState(() {});

  String? _currentTrackId() => ReadAloud.i.active
      ? 'read_aloud_${ReadAloud.i.book?.id}'
      : Player.i.book?.id;

  void _checkAudioChange() {
    final curId = _currentTrackId();
    final activeNow = Shell._isMiniPlayerActive();
    var needsRebuild = activeNow != _lastMiniActive;
    _lastMiniActive = activeNow;
    if (curId != _lastTrackId) {
      _lastTrackId = curId;
      if (curId != null && _miniPlayerDismissed) {
        _miniPlayerDismissed = false;
        needsRebuild = true;
      }
    }
    if (needsRebuild && mounted) {
      setState(() {});
    }
  }

  static const _tabs = [
    (AppIcons.home, AppIcons.homeActive, 'Home'),
    (AppIcons.library, AppIcons.libraryActive, 'Library'),
    (AppIcons.audio, AppIcons.audioActive, 'Audio'),
    (AppIcons.podcasts, AppIcons.podcastsActive, 'Podcasts'),
    (AppIcons.settings, AppIcons.settingsActive, 'Settings'),
  ];

  void _onTabTap(int i) {
    AppMotion.hapticLight();
    if (_tab == i) {
      if (i == 0) {
        _homeKey.currentState?.scrollToTop();
      }
      PrimaryScrollController.maybeOf(context)?.animateTo(
        0,
        duration: AppMotion.sheetSpring,
        curve: AppMotion.easeOutCubic,
      );
    } else {
      shellTab.value = i;
    }
  }

  Widget _wrapTabWithClearance(BuildContext context, double clearance, Widget child) {
    if (clearance <= 0) return child;
    return MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: Padding(
        padding: EdgeInsets.only(bottom: clearance),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final miniVisible = !_miniPlayerDismissed && Shell._isMiniPlayerActive();
    final clearance = Shell.bottomPadding(context, miniPlayerVisible: miniVisible);

    final List<Widget> tabChildren;
    if (widget.tabs != null) {
      tabChildren = [
        for (final tab in widget.tabs!)
          _wrapTabWithClearance(context, clearance, tab),
      ];
    } else {
      tabChildren = [
        _wrapTabWithClearance(context, clearance, HomeScreen(key: _homeKey)),
        _wrapTabWithClearance(context, clearance, const LibraryScreen()),
        _wrapTabWithClearance(context, clearance, const AudiobooksScreen()),
        _wrapTabWithClearance(context, clearance, const PodcastsScreen()),
        _wrapTabWithClearance(context, clearance, const SettingsScreen()),
      ];
    }

    final int safeIndex = tabChildren.isEmpty ? 0 : _tab.clamp(0, tabChildren.length - 1);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: t.bg,
        body: _ShellClearanceScope(
          miniPlayerVisible: miniVisible,
          bottomClearance: clearance,
          child: Stack(
            children: [
              IndexedStack(
                index: safeIndex,
                children: tabChildren,
              ),
              Positioned(
                key: const Key('shell_floating_overlay'),
                left: 16,
                right: 16,
                bottom: math.max(16.0, bottomInset),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!_miniPlayerDismissed)
                      FloatingMiniPlayer(
                        onDismiss: () => setState(() => _miniPlayerDismissed = true),
                      ),
                    _buildFloatingNav(t),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingNav(Tokens t) {
    return SizedBox(
      height: Shell.navBarHeight,
      child: GlassFloat(
        radius: 32,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: _tab == i,
                  label: _tabs[i].$3,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _onTabTap(i),
                    child: _buildNavItem(t, i),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(Tokens t, int i) {
    final on = _tab == i;
    final iconData = on ? _tabs[i].$2 : _tabs[i].$1;
    final fg = on ? t.accentText : t.textSecondary;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          iconData,
          size: 24,
          color: fg,
        ),
        const SizedBox(height: 4),
        Text(
          _tabs[i].$3,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.navLabel(
            color: fg,
          ),
        ),
      ],
    );
  }
}

class FloatingMiniPlayer extends StatelessWidget {
  const FloatingMiniPlayer({super.key, required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([Player.i, ReadAloud.i]),
      builder: (context, _) {
        final r = ReadAloud.i;
        final pl = Player.i;
        final isReadAloud = r.active;
        final Book? readBook = isReadAloud ? r.book : null;
        final Audiobook? audioBook = !isReadAloud ? pl.book : null;

        if (readBook == null && audioBook == null) return const SizedBox.shrink();

        final String id = readBook?.id ?? audioBook!.id;
        final String title = readBook?.title ?? audioBook!.title;
        final String subtitle = isReadAloud
            ? (r.chapter.isNotEmpty ? r.chapter : 'Reading aloud')
            : (pl.error ?? pl.current?.title ?? 'Audiobook');

        final dur = isReadAloud ? 1.0 : (pl.duration.inMilliseconds.toDouble());
        final pos = isReadAloud
            ? r.fraction.clamp(0.0, 1.0)
            : (dur > 0 ? (pl.position.inMilliseconds / dur).clamp(0.0, 1.0) : 0.0);

        final isPlaying = isReadAloud ? r.playing : pl.playing;

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Dismissible(
            key: ValueKey('mini_player_${id}_$isReadAloud'),
            direction: DismissDirection.down,
            onDismissed: (_) => onDismiss(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (isReadAloud && readBook != null) {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ReaderScreen(book: readBook)),
                  );
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      fullscreenDialog: true,
                      builder: (_) => const PlayerScreen(),
                    ),
                  );
                }
              },
              child: SizedBox(
                height: 56,
                child: GlassFloat(
                  radius: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Stack(
                    children: [
                      Align(
                        alignment: Alignment.center,
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: isReadAloud
                                    ? Cover(readBook!)
                                    : AudioCover(audioBook!, shadow: false, radius: 10),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.callout(color: t.textPrimary)
                                        .copyWith(fontSize: 15, height: 1.2, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.subhead(color: t.textSecondary)
                                        .copyWith(fontSize: 13, height: 1.2, fontWeight: FontWeight.w400),
                                  ),
                                ],
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: isPlaying ? 'Pause $title' : 'Play $title',
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  AppMotion.hapticLight();
                                  if (isReadAloud) {
                                    r.toggle();
                                  } else {
                                    pl.toggle();
                                  }
                                },
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                    child: Icon(
                                      isPlaying ? AppIcons.pause : AppIcons.play,
                                      size: 22,
                                      color: t.accentText,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Dismiss mini player',
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  AppMotion.hapticLight();
                                  if (isReadAloud) {
                                    r.stop();
                                  } else {
                                    pl.close();
                                  }
                                },
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                    child: Icon(
                                      AppIcons.close,
                                      size: 16,
                                      color: t.textTertiary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: LinearProgressX(
                          progress: pos,
                          height: 2,
                          color: t.accent,
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
