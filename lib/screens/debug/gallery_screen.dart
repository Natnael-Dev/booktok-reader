import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/glass.dart';
import '../../core/icons.dart';
import '../../core/theme.dart';
import '../../core/type.dart';
import '../../core/ui.dart';

/// Debug-only Component Gallery displaying all shared components, controls,
/// typography, and states for visual QA and parity verification.
///
/// **Gating mechanism:**
/// 1. Navigation to this screen from Settings is guarded by `if (kDebugMode)`.
///    Since `kDebugMode` is a compile-time constant `false` in profile and release builds,
///    the Flutter compiler's tree shaker strips the navigation call entirely.
/// 2. If instantiated directly in release mode, the screen renders an empty fallback.
class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({super.key});

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  bool _toggleVal = true;
  bool _chipVal1 = true;
  bool _chipVal2 = false;
  String _segmentedVal = 'all';
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const SizedBox.shrink();
    }

    final t = Tokens.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
          // 1. Typography Scale
          const SectionTitle(title: 'Typography Scale'),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Display 34/40 800', style: AppType.display(color: t.textPrimary)),
                const SizedBox(height: 8),
                Text('Title 1 28/34 700', style: AppType.title1(color: t.textPrimary)),
                const SizedBox(height: 8),
                Text('Title 2 22/28 700', style: AppType.title2(color: t.textPrimary)),
                const SizedBox(height: 8),
                Text('Headline 17/22 600', style: AppType.headline(color: t.textPrimary)),
                const SizedBox(height: 8),
                Text('Body 16/24 400', style: AppType.body(color: t.textPrimary)),
                const SizedBox(height: 8),
                Text('Callout 15/22 400', style: AppType.callout(color: t.textPrimary)),
                const SizedBox(height: 8),
                Text('Subhead 13/18 500', style: AppType.subhead(color: t.textSecondary)),
                const SizedBox(height: 8),
                Text('Footnote 12/16 400', style: AppType.footnote(color: t.textSecondary)),
                const SizedBox(height: 8),
                Text('Caption 12/16 500', style: AppType.caption(color: t.textSecondary)),
                const SizedBox(height: 8),
                Text('Literata Reading Serif 16/24', style: AppType.reading(color: t.textPrimary)),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 2. Buttons
          const SectionTitle(title: 'Buttons'),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PrimaryButton('Primary Pill Button', expand: true, onTap: () {}),
                const SizedBox(height: 12),
                PrimaryButton('Primary with Icon', icon: AppIcons.sparkles, expand: true, onTap: () {}),
                const SizedBox(height: 12),
                PrimaryButton('Primary Ghost (Borderless)', ghost: true, expand: true, onTap: () {}),
                const SizedBox(height: 12),
                const PrimaryButton('Primary Disabled', expand: true),
                const SizedBox(height: 12),
                const PrimaryButton('Primary Loading', loading: true, expand: true),
                const SizedBox(height: 12),
                SecondaryButton(label: 'Secondary Button', icon: AppIcons.bookmark, onPressed: () {}),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 12,
                  children: [
                    TextButtonX(label: 'Text Button', onPressed: () {}),
                    IconCircleButton(icon: AppIcons.search, tooltip: 'Bare (default)', onPressed: () {}),
                    IconCircleButton(icon: AppIcons.back, circle: true, tooltip: 'Backdrop circle', onPressed: () {}),
                    PlayButton(playing: _playing, onPressed: () => setState(() => _playing = !_playing)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 3. Selection & Controls
          const SectionTitle(title: 'Controls & Inputs'),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AppChip(
                      label: 'Fiction',
                      selected: _chipVal1,
                      onSelected: (v) => setState(() => _chipVal1 = v),
                    ),
                    AppChip(
                      label: 'History',
                      icon: AppIcons.bookOpen,
                      selected: _chipVal2,
                      onSelected: (v) => setState(() => _chipVal2 = v),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SegmentedX<String>(
                  values: const ['all', 'books', 'audio'],
                  labels: const ['All', 'Books', 'Audio'],
                  value: _segmentedVal,
                  onChanged: (v) => setState(() => _segmentedVal = v),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text('Toggle Switch', style: AppType.body(color: t.textPrimary)),
                    ),
                    const SizedBox(width: 12),
                    ToggleX(value: _toggleVal, onChanged: (v) => setState(() => _toggleVal = v)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 4. Inset Grouped List Rows (ListRowX)
          const SectionTitle(title: 'List Rows & Settings Tiles'),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListRowX(
                  title: 'Theme & Appearance',
                  subtitle: 'Pure black Zen mode',
                  leading: SettingsTileIcon(icon: AppIcons.sun, color: t.settingsTileOrange),
                  trailing: const Icon(AppIcons.chevronRight, size: 18),
                  showDivider: true,
                  onTap: () {},
                ),
                ListRowX(
                  title: 'Cloud & Backup',
                  subtitle: 'Daily local database backup',
                  leading: SettingsTileIcon(icon: AppIcons.download, color: t.settingsTileBlue),
                  trailing: const Icon(AppIcons.chevronRight, size: 18),
                  showDivider: true,
                  onTap: () {},
                ),
                ListRowX(
                  title: 'Storage & Cache',
                  subtitle: '12 MB temporary cache',
                  leading: SettingsTileIcon(icon: AppIcons.folder, color: t.settingsTileTeal),
                  trailing: const Icon(AppIcons.chevronRight, size: 18),
                  onTap: () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 5. Settings Tile Palette (§1 & §11)
          const SectionTitle(title: 'Settings Tile Palette'),
          GlassCard(
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceAround,
                spacing: 8,
                runSpacing: 12,
                children: [
                  SettingsTileIcon(icon: AppIcons.sparkles, color: t.settingsTileBlue),
                  SettingsTileIcon(icon: AppIcons.timer, color: t.settingsTileOrange),
                  SettingsTileIcon(icon: AppIcons.delete, color: t.settingsTileRed),
                  SettingsTileIcon(icon: AppIcons.check, color: t.settingsTileGreen),
                  SettingsTileIcon(icon: AppIcons.bookmark, color: t.settingsTileIndigo),
                  SettingsTileIcon(icon: AppIcons.audio, color: t.settingsTileTeal),
                  SettingsTileIcon(icon: AppIcons.settings, color: t.settingsTileGrey),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 6. Modal Bottom Sheet Trigger (§9)
          const SectionTitle(title: 'Bottom Sheet (36x5 Grab Handle)'),
          GlassCard(
            child: PrimaryButton(
              'Show Contract Bottom Sheet',
              expand: true,
              onTap: () => showSheet(
                context,
                builder: (ctx) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Modal Bottom Sheet', style: AppType.title2(color: t.textPrimary)),
                      const SizedBox(height: 8),
                      Text('Top radius 28dp, grab handle 36x5dp, surface fill #1C1C1E.',
                          style: AppType.body(color: t.textSecondary)),
                      const SizedBox(height: 24),
                      PrimaryButton('Dismiss', expand: true, onTap: () => Navigator.pop(ctx)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 7. Large Title Scaffold Demo Trigger (§5)
          const SectionTitle(title: 'Large Title Scaffold (§5)'),
          GlassCard(
            child: SecondaryButton(
              label: 'Open Large Title Demo',
              icon: AppIcons.bookOpen,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LargeTitleScaffold(
                    title: 'Large Title Demo',
                    actions: [
                      IconCircleButton(icon: AppIcons.search, tooltip: 'Search', onPressed: () {}),
                      IconCircleButton(icon: AppIcons.plus, tooltip: 'Add', color: t.accentText, onPressed: () {}),
                    ],
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.all(20),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GlassCard(
                                child: Text('Demo Item #$index', style: AppType.body(color: t.textPrimary)),
                              ),
                            ),
                            childCount: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 4. Progress & Feedback
          const SectionTitle(title: 'Progress & Skeletons'),
          GlassCard(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: const [
                    ProgressRing(progress: 0.72, size: 56),
                    ProgressRing(progress: 0.35, size: 56),
                    ProgressRing(progress: 1.0, size: 56),
                  ],
                ),
                const SizedBox(height: 16),
                const LinearProgressX(progress: 0.65, height: 4),
                const SizedBox(height: 16),
                const Skeleton(height: 20, width: double.infinity),
                const SizedBox(height: 8),
                const Skeleton(height: 14, width: 180),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 5. Feedback & Dialogs
          const SectionTitle(title: 'Dialogs & Feedback'),
          GlassCard(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(17.0) / 17.0;
                final stack = constraints.maxWidth < 340 * textScale;
                final toastButton = SecondaryButton(
                  label: 'Show Toast',
                  onPressed: () => ToastX.show(context, 'This is a floating glass toast!'),
                );
                final confirmButton = SecondaryButton(
                  label: 'Show Confirm',
                  onPressed: () => ConfirmX.show(
                    context,
                    title: 'Delete Book?',
                    message: 'This will remove the file from your local library.',
                  ),
                );
                if (stack) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      toastButton,
                      const SizedBox(height: 12),
                      confirmButton,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: toastButton),
                    const SizedBox(width: 12),
                    Expanded(child: confirmButton),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // 6. Empty State
          const SectionTitle(title: 'Empty State'),
          GlassCard(
            child: EmptyState(
              icon: AppIcons.library,
              title: 'No Books Found',
              subtitle: 'Import EPUB or PDF files to get started.',
              action: PrimaryButton('Import files', icon: AppIcons.download, onTap: () {}),
            ),
          ),
          const SizedBox(height: 40),
        ],
      );
  }
}
