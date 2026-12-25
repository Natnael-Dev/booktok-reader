import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/settings.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../services/ai.dart';
import '../services/backup.dart';
import '../services/folders.dart';
import '../services/podcasts.dart';
import '../services/speech.dart';
import 'ai_sheets.dart';
import 'debug/gallery_screen.dart';
import 'downloads_screen.dart';
import 'folders_screen.dart';
import 'goals_sheet.dart';
import 'listen_sheet.dart';
import 'reader/reader_sheets.dart';
import 'widgets_screen.dart';

const _profileDefaultName = '';
const _appVersion = '1.0.0';

void openSettings(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));

/// Settings index: iOS inset-grouped cards, one coloured icon square per row.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _editProfile(BuildContext context) {
    haptic();
    showSheet(context, builder: (ctx) => const _ProfileEditor());
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return LargeTitleScaffold(
      title: 'Settings',
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          sliver: SliverToBoxAdapter(
            child: ListenableBuilder(
              listenable: Settings.i,
              builder: (context, _) {
                final s = Settings.i;
                final hasName = s.userName.trim().isNotEmpty;
                final name = hasName ? s.userName.trim() : 'Add your name';
                final initial = hasName ? s.userName.trim().substring(0, 1).toUpperCase() : '';
                final ai = Ai.configured;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Card(
                      children: [
                        _ProfileRow(
                          initial: initial,
                          name: name,
                          subtitle: 'Daily goal ${s.dailyGoalMinutes} min',
                          onTap: () => _editProfile(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    _Group('Reading', [
                      _NavRow(
                        icon: LucideIcons.type,
                        color: t.settingsTileBlue,
                        title: 'Type',
                        value: '${s.fontFamily} · ${s.fontSize.round()} pt',
                        onTap: () => _openPage(context, 'Type', const TypeControls()),
                      ),
                      _NavRow(
                        icon: LucideIcons.palette,
                        color: t.settingsTileIndigo,
                        title: 'Appearance',
                        value: 'Colours, night mode, haptics',
                        onTap: () => _openPage(context, 'Appearance', const _AppearancePage()),
                      ),
                      _NavRow(
                        icon: LucideIcons.move,
                        color: t.settingsTileTeal,
                        title: 'Motion & gestures',
                        value: 'Auto-scroll, tap zones',
                        onTap: () => _openPage(context, 'Motion & gestures', const _MotionPage()),
                      ),
                      _SwitchRow(
                        icon: LucideIcons.image,
                        color: t.settingsTileGrey,
                        title: 'Progress on covers',
                        value: s.showProgressOnCovers,
                        onChanged: (v) => s.showProgressOnCovers = v,
                      ),
                    ]),
                    const SizedBox(height: 28),
                    _Group('Listening', [
                      _NavRow(
                        icon: LucideIcons.mic,
                        color: t.settingsTileGreen,
                        title: 'Read-aloud voices',
                        value: Speech.summary,
                        onTap: () => _openPage(context, 'Read-aloud voices', const ListenPanel()),
                      ),
                      _NavRow(
                        icon: LucideIcons.playCircle,
                        color: t.settingsTileIndigo,
                        title: 'Playback',
                        value: s.openPlayerOnPlay ? 'Full player' : 'Mini player',
                        onTap: () => _openPage(context, 'Playback', const _PlayerPage()),
                      ),
                      _NavRow(
                        icon: LucideIcons.bell,
                        color: t.settingsTileRed,
                        title: 'New-episode alerts',
                        value: s.podcastAlerts ? 'Every ${s.podcastCheckHours}h' : 'Off',
                        onTap: () => _openPage(context, 'New-episode alerts', const _PodcastAlertsPage()),
                      ),
                      _NavRow(
                        icon: LucideIcons.download,
                        color: t.settingsTileBlue,
                        title: 'Downloads',
                        value: 'Episodes and audiobooks',
                        onTap: () => openDownloads(context),
                      ),
                    ]),
                    const SizedBox(height: 28),
                    _Group('Library', [
                      _NavRow(
                        icon: LucideIcons.layoutGrid,
                        color: t.settingsTileBlue,
                        title: 'Library layout',
                        value: s.libraryGrid ? 'Covers' : 'List',
                        onTap: () => _openPage(context, 'Library layout', const _LibraryPage()),
                      ),
                      _SwitchRow(
                        icon: LucideIcons.cloudDownload,
                        color: t.settingsTileGrey,
                        title: 'Auto-fetch metadata',
                        value: s.autoFetchMetadata,
                        onChanged: (v) => s.autoFetchMetadata = v,
                      ),
                      _NavRow(
                        icon: LucideIcons.folder,
                        color: t.settingsTileOrange,
                        title: 'Collections',
                        value: 'Books, audio, podcasts',
                        onTap: () => _openPage(context, 'Collections', const _CollectionsPage()),
                      ),
                    ]),
                    const SizedBox(height: 28),
                    _Group('Goals & widgets', [
                      _NavRow(
                        icon: LucideIcons.target,
                        color: t.settingsTileOrange,
                        title: 'Goals',
                        value: '${s.dailyGoalMinutes} min a day',
                        onTap: () => showGoals(context),
                      ),
                      _NavRow(
                        icon: LucideIcons.layoutTemplate,
                        color: t.settingsTileTeal,
                        title: 'Home-screen widgets',
                        value: 'Home-screen stats',
                        onTap: () => openStatWidgets(context),
                      ),
                    ]),
                    const SizedBox(height: 28),
                    _Group('AI', [
                      _NavRow(
                        icon: LucideIcons.sparkles,
                        color: t.settingsTileIndigo,
                        title: 'AI assistant & keys',
                        value: ai ? Ai.model : 'Not connected',
                        onTap: () => _openPage(context, 'AI assistant & keys', const _AiPage()),
                      ),
                    ]),
                    const SizedBox(height: 28),
                    _Group('Data', [
                      _NavRow(
                        icon: LucideIcons.hardDriveDownload,
                        color: t.settingsTileGreen,
                        title: 'Backup & restore',
                        value: 'Export or import JSON',
                        onTap: () => _openPage(context, 'Backup & restore', const _DataPage()),
                      ),
                      _NavRow(
                        icon: LucideIcons.database,
                        color: t.settingsTileGrey,
                        title: 'Storage used',
                        value: 'Clean cached media',
                        onTap: () => _openPage(context, 'Storage used', const _StoragePage()),
                      ),
                    ]),
                    const SizedBox(height: 28),
                    _Group('About', [
                      _NavRow(
                        icon: LucideIcons.info,
                        color: t.settingsTileGrey,
                        title: 'Version',
                        value: '$_appVersion (BookTok)',
                        onTap: () {},
                      ),
                      _NavRow(
                        icon: LucideIcons.fileText,
                        color: t.settingsTileGrey,
                        title: 'Licences',
                        value: 'Inter and Literata (OFL), others',
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: 'BookTok',
                          applicationVersion: _appVersion,
                        ),
                      ),
                      if (kDebugMode)
                        _NavRow(
                          icon: LucideIcons.sliders,
                          color: t.settingsTileGrey,
                          title: 'Component gallery',
                          value: 'Debug builds only',
                          onTap: () => _openPage(context, 'Component gallery', const ComponentGalleryScreen()),
                        ),
                    ]),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Pushed settings page: same grouped style, large title, back chevron.
class _SubPage extends StatelessWidget {
  const _SubPage({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LargeTitleScaffold(
      title: title,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          sliver: SliverToBoxAdapter(child: child),
        ),
      ],
    );
  }
}

void _openPage(BuildContext context, String title, Widget body) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => _SubPage(title: title, child: body)));
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.rows);
  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title, style: AppType.subhead(color: t.muted)),
        ),
        _Card(children: rows),
      ],
    );
  }
}

/// One soft card (no border) holding inset-divided rows.
class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(Tokens.radiusCard),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(height: 1, indent: 60, color: t.line.withValues(alpha: 0.1)),
          ],
        ],
      ),
    );
  }
}

class _RowShell extends StatelessWidget {
  const _RowShell({required this.onTap, required this.child});
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap == null
          ? null
          : () {
              haptic();
              onTap!();
            },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: child,
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return _RowShell(
      onTap: onTap,
      child: Row(
        children: [
          SettingsTileIcon(icon: icon, color: color),
          const SizedBox(width: 14),
          Expanded(child: Text(title, style: AppType.body(color: t.textPrimary))),
          if (value.isNotEmpty)
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppType.subhead(color: t.muted),
              ),
            ),
          const SizedBox(width: 6),
          Icon(LucideIcons.chevronRight, size: 16, color: t.muted),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color color;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return _RowShell(
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          SettingsTileIcon(icon: icon, color: color),
          const SizedBox(width: 14),
          Expanded(child: Text(title, style: AppType.body(color: t.textPrimary))),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.initial,
    required this.name,
    required this.subtitle,
    required this.onTap,
  });

  final String initial;
  final String name;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return _RowShell(
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: t.settingsTileBlue.withValues(alpha: 0.2),
            child: initial.isEmpty
                ? Icon(LucideIcons.user, color: t.settingsTileBlue, size: 22)
                : Text(initial, style: AppType.headline(color: t.accentText)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppType.headline(color: t.textPrimary)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppType.subhead(color: t.muted)),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, size: 16, color: t.muted),
        ],
      ),
    );
  }
}

class _ProfileEditor extends StatefulWidget {
  const _ProfileEditor();

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  late final TextEditingController _name =
      TextEditingController(text: Settings.i.userName.isNotEmpty ? Settings.i.userName : _profileDefaultName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    Settings.i.userName = _name.text.trim();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: ListenableBuilder(
          listenable: Settings.i,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Profile', style: AppType.title2(color: t.textPrimary)),
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(labelText: 'Name', hintText: 'Enter your name'),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 12),
              SettingSlider(
                title: 'Daily goal',
                hint: 'Minutes of reading or listening each day',
                value: Settings.i.dailyGoalMinutes,
                min: 5,
                max: 240,
                step: 5,
                unit: 'min',
                onChanged: (v) => Settings.i.dailyGoalMinutes = v,
              ),
              const SizedBox(height: 16),
              PrimaryButton('Save', expand: true, onTap: _save),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppearancePage extends StatelessWidget {
  const _AppearancePage();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LightControls(),
          const SizedBox(height: 20),
          SettingToggle(
            title: 'Haptic feedback',
            hint: 'Subtle vibrations when interacting with controls',
            value: Settings.i.haptics,
            onChanged: (v) => Settings.i.haptics = v,
          ),
        ],
      ),
    );
  }
}

/// Basic gesture and motion controls. Swipe and edge tuning live under Advanced.
class _MotionPage extends StatelessWidget {
  const _MotionPage();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SliderRow(
              label: 'Auto-scroll speed',
              value: s.autoScrollSpeed,
              min: 5,
              max: 300,
              format: (v) => '${v.round()} px/s',
              onChanged: (v) => s.autoScrollSpeed = v,
            ),
            SettingToggle(
              title: 'Pause auto-scroll while touching',
              value: s.autoScrollPauseOnTouch,
              onChanged: (v) => s.autoScrollPauseOnTouch = v,
            ),
            SettingToggle(
              title: 'Tap zones',
              hint: 'Tap top or bottom to turn the page; centre for controls',
              value: s.tapZones,
              onChanged: (v) => s.tapZones = v,
            ),
            SettingToggle(
              title: 'Volume keys turn pages',
              hint: 'They change the volume while audio plays.',
              value: s.volumePaging,
              onChanged: (v) => s.volumePaging = v,
            ),
            if (s.volumePaging) ...[
              const SizedBox(height: 8),
              const Label('Next page'),
              const SizedBox(height: 8),
              Segmented<bool>(
                values: const [false, true],
                labels: const ['Volume down', 'Volume up'],
                value: s.volumePagingSwapped,
                onChanged: (v) => s.volumePagingSwapped = v,
              ),
              const SizedBox(height: 8),
            ],
            SettingToggle(
              title: 'Keep screen awake',
              value: s.keepAwake,
              onChanged: (v) => s.keepAwake = v,
            ),
            SettingToggle(
              title: 'Immersive reading',
              hint: 'Hide system bars while reading',
              value: s.immersive,
              onChanged: (v) => s.immersive = v,
            ),
            SettingToggle(
              title: 'Status line',
              hint: 'Chapter, progress and clock while reading',
              value: s.showReaderHud,
              onChanged: (v) => s.showReaderHud = v,
            ),
            SettingToggle(
              title: 'Clock in status line',
              value: s.showClock,
              onChanged: (v) => s.showClock = v,
            ),
            const SizedBox(height: 20),
            _Card(children: [
              _NavRow(
                icon: LucideIcons.sliders,
                color: Tokens.of(context).settingsTileTeal,
                title: 'Advanced',
                value: 'Swipe mode, edge gestures',
                onTap: () => _openPage(context, 'Advanced', const _AdvancedMotionPage()),
              ),
            ]),
          ],
        );
      },
    );
  }
}

class _AdvancedMotionPage extends StatelessWidget {
  const _AdvancedMotionPage();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Label('Swipe mode'),
            const SizedBox(height: 8),
            const SwipeControls(),
            const SizedBox(height: 12),
            SliderRow(
              label: 'Auto WPM',
              value: s.swipeWpm.toDouble(),
              min: 100,
              max: 600,
              divisions: 50,
              format: (v) => '${v.round()}',
              onChanged: (v) => s.swipeWpm = v.round(),
            ),
            SettingToggle(
              title: 'Auto-advance cards',
              value: s.swipeAuto,
              onChanged: (v) => s.swipeAuto = v,
            ),
            SettingToggle(
              title: 'Swipe sideways',
              hint: 'Horizontal instead of vertical',
              value: s.swipeHorizontal,
              onChanged: (v) => s.swipeHorizontal = v,
            ),
            const SizedBox(height: 12),
            const Label('Brightness edge'),
            const SizedBox(height: 8),
            _EdgePicker(value: s.brightnessEdge, onChanged: (v) => s.brightnessEdge = v),
            const SizedBox(height: 12),
            const Label('Font size edge'),
            const SizedBox(height: 8),
            _EdgePicker(value: s.fontSizeEdge, onChanged: (v) => s.fontSizeEdge = v),
          ],
        );
      },
    );
  }
}

class _EdgePicker extends StatelessWidget {
  const _EdgePicker({required this.value, required this.onChanged});
  final EdgeSide value;
  final ValueChanged<EdgeSide> onChanged;

  @override
  Widget build(BuildContext context) {
    return Segmented<EdgeSide>(
      values: EdgeSide.values,
      labels: const ['Left', 'Right', 'Both', 'Off'],
      value: value,
      onChanged: onChanged,
    );
  }
}

class _PlayerPage extends StatelessWidget {
  const _PlayerPage();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) => SettingToggle(
        title: 'Open full player on play',
        hint: 'When you start playing an episode or book, open the full-screen player immediately.',
        value: Settings.i.openPlayerOnPlay,
        onChanged: (v) => Settings.i.openPlayerOnPlay = v,
      ),
    );
  }
}

class _LibraryPage extends StatelessWidget {
  const _LibraryPage();

  static const _sorts = ['recent', 'title', 'author', 'progress'];
  static const _sortLabels = ['Recent', 'Title', 'Author', 'Progress'];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SettingToggle(
              title: 'Show covers in a grid',
              hint: 'Off shows a list of titles',
              value: s.libraryGrid,
              onChanged: (v) => s.libraryGrid = v,
            ),
            const SizedBox(height: 12),
            const Label('Sort by'),
            const SizedBox(height: 8),
            Segmented<String>(
              values: _sorts,
              labels: _sortLabels,
              value: _sorts.contains(s.librarySort) ? s.librarySort : 'recent',
              onChanged: (v) => s.librarySort = v,
            ),
          ],
        );
      },
    );
  }
}

class _CollectionsPage extends StatelessWidget {
  const _CollectionsPage();

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return _Card(children: [
      _NavRow(
        icon: LucideIcons.bookOpen,
        color: t.settingsTileBlue,
        title: 'Books',
        value: '',
        onTap: () => openFolders(context, FolderKind.books),
      ),
      _NavRow(
        icon: LucideIcons.headphones,
        color: t.settingsTileGreen,
        title: 'Audio',
        value: '',
        onTap: () => openFolders(context, FolderKind.audio),
      ),
      _NavRow(
        icon: LucideIcons.podcast,
        color: t.settingsTileIndigo,
        title: 'Podcasts',
        value: '',
        onTap: () => openFolders(context, FolderKind.podcasts),
      ),
    ]);
  }
}

class _PodcastAlertsPage extends StatefulWidget {
  const _PodcastAlertsPage();

  @override
  State<_PodcastAlertsPage> createState() => _PodcastAlertsPageState();
}

class _PodcastAlertsPageState extends State<_PodcastAlertsPage> {
  bool _checking = false;
  String? _result;

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _result = null;
    });
    final n = await Podcasts.i.checkNow().catchError((_) => -1);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _result = n < 0
          ? 'Couldn\'t check. Are you online?'
          : (n == 0 ? 'No new episodes.' : '$n new episode${n == 1 ? '' : 's'}: see your notifications.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SettingToggle(
              title: 'Alert me to new episodes',
              hint: 'Checks your subscribed shows even when the app is closed.',
              value: s.podcastAlerts,
              onChanged: (v) {
                s.podcastAlerts = v;
                Podcasts.i.syncBackgroundCheck();
              },
            ),
            if (s.podcastAlerts)
              SettingSlider(
                title: 'Check every',
                hint: 'Android selects the battery-optimized schedule window.',
                value: s.podcastCheckHours,
                min: 1,
                max: 24,
                unit: 'hours',
                onChanged: (v) {
                  s.podcastCheckHours = v;
                  Podcasts.i.syncBackgroundCheck();
                },
              ),
            const SizedBox(height: 12),
            PrimaryButton(
              _checking ? 'Checking…' : 'Check now',
              ghost: true,
              icon: LucideIcons.refreshCw,
              expand: true,
              onTap: _checking ? null : _check,
            ),
            if (_result != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_result!, style: AppType.body(color: t.muted)),
              ),
          ],
        );
      },
    );
  }
}

class _AiPage extends StatelessWidget {
  const _AiPage();

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AiKeysPanel(),
            const SizedBox(height: 14),
            _Card(children: [
              _NavRow(
                icon: LucideIcons.cpu,
                color: t.settingsTileIndigo,
                title: 'Model',
                value: Ai.model,
                onTap: () => pickModel(context),
              ),
            ]),
            const SizedBox(height: 20),
            const Label('Explanation level'),
            const SizedBox(height: 8),
            Segmented<String>(
              values: const ['simple', 'clear', 'expert'],
              labels: const ['Simple', 'Clear', 'Expert'],
              value: s.aiLevel,
              onChanged: (v) => s.aiLevel = v,
            ),
            const SizedBox(height: 14),
            const Label('Answer language'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final l in const ['English', 'Spanish', 'French', 'German', 'Amharic', 'Arabic', 'Chinese', 'Japanese'])
                  Tag(l, filled: s.aiLanguage == l, onTap: () => s.aiLanguage = l),
              ],
            ),
            const SizedBox(height: 12),
            SettingToggle(
              title: 'Spoiler guard',
              hint: 'AI never reveals details beyond your current reading progress',
              value: s.aiSpoilerGuard,
              onChanged: (v) => s.aiSpoilerGuard = v,
            ),
          ],
        );
      },
    );
  }
}

class _DataPage extends StatefulWidget {
  const _DataPage();

  @override
  State<_DataPage> createState() => _DataPageState();
}

class _DataPageState extends State<_DataPage> {
  bool _busy = false;
  String? _result;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final dir = await getTemporaryDirectory();
      final now = DateTime.now();
      final f = File(p.join(dir.path, 'booktok-backup-${now.year}-${pad(now.month)}-${pad(now.day)}.json'));
      await f.writeAsString(const JsonEncoder.withIndent(' ').convert(Backup.export()));
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'application/json')], subject: 'BookTok backup'));
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final files = await FilePicker.pickFiles(dialogTitle: 'Choose a BookTok backup');
    final path = files.firstOrNull?.path;
    if (path == null || !mounted) return;
    setState(() {
      _busy = true;
      _result = null;
    });
    try {
      final j = await Backup.read(path);
      if (!mounted) return;
      int count(String k) => (j[k] as List?)?.length ?? 0;
      final date = DateTime.tryParse('${j['exportedAt'] ?? ''}');
      final ok = await confirm(
        context,
        'Import backup',
        '${date == null ? 'This backup' : 'From ${date.day}.${date.month}.${date.year}'}: ${count('books')} books, ${count('audiobooks')} audiobooks.\n\nThis merges with your current library without deleting any records.',
      );
      if (!ok || !mounted) return;
      final r = await Backup.restore(j);
      if (!mounted) return;
      setState(() {
        _result = [
          'Added ${r.books} books, ${r.audiobooks} audiobooks, ${r.shows} shows, ${r.episodes} episodes and ${r.notes} highlights or bookmarks.',
          if (r.missingBooks > 0) '${r.missingBooks} books weren\'t added because their files aren\'t on this device.',
        ].join('\n\n');
      });
    } catch (e) {
      if (mounted) setState(() => _result = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'A backup holds your library, progress, highlights, bookmarks, notes, ratings, collections, stats, and settings.',
          style: AppType.body(color: t.textPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          'It does not include large book files or API keys.',
          style: AppType.subhead(color: t.muted),
        ),
        const SizedBox(height: 18),
        PrimaryButton('Export backup', icon: LucideIcons.download, expand: true, onTap: _busy ? null : _export),
        const SizedBox(height: 8),
        PrimaryButton('Import backup', ghost: true, icon: LucideIcons.upload, expand: true, onTap: _busy ? null : _import),
        if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
        if (_result != null) ...[
          const SizedBox(height: 14),
          _Card(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_result!, style: AppType.body(color: t.textPrimary)),
            ),
          ]),
        ],
      ],
    );
  }
}

class _StoragePage extends StatefulWidget {
  const _StoragePage();

  @override
  State<_StoragePage> createState() => _StoragePageState();
}

class _StoragePageState extends State<_StoragePage> {
  int _cacheBytes = 0;
  bool _clearing = false;

  @override
  void initState() {
    super.initState();
    _calcCache();
  }

  Future<void> _calcCache() async {
    try {
      final temp = await getTemporaryDirectory();
      var total = 0;
      if (temp.existsSync()) {
        for (final f in temp.listSync(recursive: true, followLinks: false)) {
          if (f is File) {
            total += f.lengthSync();
          }
        }
      }
      if (mounted) setState(() => _cacheBytes = total);
    } catch (_) {}
  }

  Future<void> _clearCache() async {
    setState(() => _clearing = true);
    try {
      final temp = await getTemporaryDirectory();
      if (temp.existsSync()) {
        for (final f in temp.listSync(followLinks: false)) {
          try {
            f.deleteSync(recursive: true);
          } catch (_) {}
        }
      }
      await _calcCache();
      if (mounted) toast(context, 'Temporary cache cleared');
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final cacheMb = (_cacheBytes / (1024 * 1024)).toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cached files and temporary document extractions take up device storage over time.',
          style: AppType.subhead(color: t.muted),
        ),
        const SizedBox(height: 16),
        _Card(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Temporary cache', style: AppType.body(color: t.textPrimary)),
                Text('$cacheMb MB', style: AppType.body(color: t.accentText)),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 16),
        PrimaryButton(
          _clearing ? 'Clearing…' : 'Clear temporary cache',
          ghost: true,
          icon: LucideIcons.trash2,
          expand: true,
          onTap: _clearing ? null : _clearCache,
        ),
      ],
    );
  }
}
