import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/icons.dart';
import '../core/search_box.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/book.dart';
import '../services/audio.dart';
import '../services/folders.dart';
import '../services/library.dart';
import '../services/podcasts.dart';
import '../widgets/collection_palette.dart';
import 'audiobook_screen.dart';
import 'book_info_screen.dart';
import 'library_screen.dart';
import 'player_screen.dart';
import 'podcasts_view.dart';

// UI strings. Sentence case, and "Collection" everywhere (never "Folder").
const _screenTitle = 'Collections';
const _newCollectionLabel = 'New collection';
const _editCollectionLabel = 'Edit collection';
const _noCollectionsLabel = 'No collections yet';
const _nameHint = 'e.g. Philosophy, Morning walk, Work';
const _favouritesLabel = 'Favourites';
const _unfiledLabel = 'Unfiled';
const _unfiledItemsTitle = 'Unfiled items';
const _nothingHereLabel = 'Nothing here yet';
const _createLabel = 'Create collection';
const _saveLabel = 'Save';
const _renameLabel = 'Edit name and colour';
const _deleteLabel = 'Delete collection';
const _removeTooltip = 'Remove from collection';
const _doneLabel = 'Done';
const _coverLabel = 'Cover image';
const _chooseImageLabel = 'Choose image';
const _changeImageLabel = 'Change';
const _useInsideLabel = 'Use what\'s inside';
const _insideHint = 'Otherwise it shows what\'s inside.';
const _colourLabel = 'Colour';

const _dotSize = 12.0;
const _swatchSize = 38.0;
const _checkSize = 32.0;
const _listBottomGap = 100.0;

Listenable get _everything =>
    Listenable.merge([Library.i, AudioLibrary.i, Podcasts.i]);

void openFolders(BuildContext context, FolderKind kind) =>
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => FoldersScreen(kind: kind)));

/// One thing that can go in a collection, whichever kind it is.
class _Item {
  const _Item({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.art,
    required this.artWidth,
    required this.folders,
    required this.toggle,
    required this.open,
    this.menu,
    this.rating = 0,
    this.favorite = false,
    this.when,
  });
  final String key;
  final String title;
  final String subtitle;
  final Widget art;
  final double artWidth;
  final List<String> folders;
  final ValueChanged<String> toggle;
  final void Function(BuildContext) open;
  final void Function(BuildContext)? menu;
  final int rating;
  final bool favorite;
  final DateTime? when;
}

List<_Item> _items(FolderKind kind) => switch (kind) {
  FolderKind.books => [
    for (final b in Library.i.books)
      _Item(
        key: b.id,
        title: b.title,
        subtitle: b.author,
        art: Cover(b),
        artWidth: 38,
        folders: b.folderIds,
        toggle: (id) => Library.i.toggleFolder(
          b,
          Library.i.folders.firstWhere((f) => f.id == id),
        ),
        open: (c) => openBook(c, b),
        menu: (c) => showBookActions(c, b),
        rating: b.rating,
        favorite: b.favorite,
        when: b.lastOpenedAt ?? b.addedAt,
      ),
    for (final s in Library.i.saved)
      _Item(
        key: s.key,
        title: s.title,
        subtitle: [
          s.author,
          s.wanted ? 'Want to read' : 'Not in your library',
        ].where((x) => x.isNotEmpty).join(' · '),
        art: NetCover(url: s.coverUrl, title: s.title),
        artWidth: 38,
        folders: s.folderIds,
        toggle: (id) => Library.i.toggleSavedFolder(s, id),
        open: (c) => openBookInfo(c, infoFrom(s)),
        menu: (c) => showBookMarks(c, infoFrom(s)),
        rating: s.mark.rating,
        favorite: s.mark.favorite,
        when: s.savedAt,
      ),
  ],
  FolderKind.audio => [
    for (final b in AudioLibrary.i.books)
      _Item(
        key: b.id,
        title: b.title,
        subtitle: b.author,
        art: AudioCover(b, shadow: false),
        artWidth: 48,
        folders: b.folderIds,
        toggle: (id) => AudioLibrary.i.toggleFolder(b, id),
        open: (c) => openAudiobook(c, b),
        menu: (c) => showAudiobookActions(c, b),
        rating: b.mark.rating,
        favorite: b.mark.favorite,
        when: b.lastPlayedAt ?? b.addedAt,
      ),
  ],
  FolderKind.podcasts => [
    for (final s in Podcasts.i.subscriptions)
      _Item(
        key: s.feedUrl,
        title: s.title,
        subtitle: s.author,
        art: PodcastArt(s.imageUrl, title: s.title),
        artWidth: 48,
        folders: Podcasts.i.foldersOf(s.feedUrl),
        toggle: (id) => Podcasts.i.toggleFolder(s.feedUrl, id),
        open: (c) => openPodcast(c, feedUrl: s.feedUrl),
        menu: (c) => showShowMenu(c, s),
        rating: Podcasts.i.showMark(s.feedUrl).rating,
        favorite: Podcasts.i.showMark(s.feedUrl).favorite,
        when: s.subscribedAt,
      ),
  ],
};

String _kindLabel(FolderKind k) => switch (k) {
  FolderKind.books => 'Books',
  FolderKind.audio => 'Audio',
  FolderKind.podcasts => 'Podcasts',
};

/// A collection's picture: the one you chose, or else what's inside it.
class FolderCover extends StatelessWidget {
  const FolderCover({
    super.key,
    required this.folder,
    required this.kind,
    this.radius,
  });
  final Folder folder;
  final FolderKind kind;
  final double? radius;

  Widget _cell(_Item i) => ClipRect(
    child: FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: 100,
        height: i.artWidth < 40 ? 150 : 100,
        child: i.art,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final path = folder.coverPath;
    final Widget child;
    if (path != null && File(path).existsSync()) {
      child = monoImage(
        Image.file(File(path), fit: BoxFit.cover, gaplessPlayback: true),
      );
    } else {
      var inside = _items(kind)
          .where((x) => x.folders.contains(folder.id))
          .take(4)
          .toList();
      if (inside.isEmpty) {
        for (final k in FolderKind.values) {
          inside = _items(k)
              .where((x) => x.folders.contains(folder.id))
              .take(4)
              .toList();
          if (inside.isNotEmpty) break;
        }
      }
      if (inside.isEmpty) {
        child = ColoredBox(
          color: Color(folder.color).withValues(alpha: .16),
          child: Center(
            child: FractionallySizedBox(
              widthFactor: .42,
              child: FittedBox(
                child: Icon(LucideIcons.folder, color: Color(folder.color)),
              ),
            ),
          ),
        );
      } else if (inside.length == 1) {
        child = _cell(inside.first);
      } else {
        final rows = switch (inside.length) {
          2 => [
            [inside[0]],
            [inside[1]],
          ],
          3 => [
            [inside[0]],
            [inside[1], inside[2]],
          ],
          _ => [
            [inside[0], inside[1]],
            [inside[2], inside[3]],
          ],
        };
        child = Column(
          children: [
            for (final row in rows)
              Expanded(
                child: Row(
                  children: [
                    for (final i in row)
                      Expanded(child: SizedBox.expand(child: _cell(i))),
                  ],
                ),
              ),
          ],
        );
      }
    }
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: t.raised,
          borderRadius: BorderRadius.circular(radius ?? Tokens.radiusControl),
          border: t.hair,
        ),
        child: child,
      ),
    );
  }
}

/// Name, cover and colour for a new collection, or an existing one (rename and recolour).
/// Deleting lives in [showFolderActions].
Future<void> showFolderEditor(
  BuildContext context, {
  Folder? folder,
  ValueChanged<Folder>? onCreated,
}) {
  final name = TextEditingController(text: folder?.name ?? '');
  var color =
      folder?.color ??
      CollectionPalette
          .colors[Library.i.folders.length % CollectionPalette.colors.length]
          .toARGB32();
  String? picked;
  var clearCover = false;
  return showSheet(
    context,
    builder: (ctx) {
      final t = Tokens.of(ctx);
      final fieldBorder = OutlineInputBorder(
        borderRadius: BorderRadius.circular(Tokens.radiusControl),
        borderSide: BorderSide.none,
      );
      return StatefulBuilder(
        builder: (ctx, setS) {
          Future<void> save() async {
            final n = name.text.trim();
            if (n.isEmpty) return;
            final Folder f;
            if (folder == null) {
              f = Library.i.addFolder(n, color: color);
            } else {
              f = folder;
              Library.i.renameFolder(f, n);
              Library.i.recolorFolder(f, color);
            }
            if (picked != null) {
              await Library.i.setFolderCover(f, picked);
            } else if (clearCover) {
              await Library.i.setFolderCover(f, null);
            }
            if (ctx.mounted) Navigator.pop(ctx);
            if (folder == null) onCreated?.call(f);
          }

          final shown = picked ?? (clearCover ? null : folder?.coverPath);

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  folder == null ? _newCollectionLabel : _editCollectionLabel,
                  style: AppType.title2(color: t.textPrimary),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: name,
                  autofocus: folder == null,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppType.body(color: t.textPrimary),
                  onSubmitted: (_) => save(),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: t.raised,
                    hintText: _nameHint,
                    hintStyle: AppType.body(color: t.textTertiary),
                    border: fieldBorder,
                    enabledBorder: fieldBorder,
                    focusedBorder: fieldBorder,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Label(_coverLabel),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 72,
                      child: shown != null && File(shown).existsSync()
                          ? AspectRatio(
                              aspectRatio: 2 / 3,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  Tokens.radiusControl,
                                ),
                                child: monoImage(
                                  Image.file(File(shown), fit: BoxFit.cover),
                                ),
                              ),
                            )
                          : (folder != null && !clearCover
                                ? FolderCover(
                                    folder: folder,
                                    kind: FolderKind.books,
                                  )
                                : AspectRatio(
                                    aspectRatio: 2 / 3,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Color(color)
                                            .withValues(alpha: .16),
                                        borderRadius: BorderRadius.circular(
                                          Tokens.radiusControl,
                                        ),
                                      ),
                                      child: Icon(
                                        LucideIcons.folder,
                                        color: Color(color),
                                      ),
                                    ),
                                  )),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ToolButton(
                            LucideIcons.image,
                            label: shown == null
                                ? _chooseImageLabel
                                : _changeImageLabel,
                            size: 38,
                            onTap: () async {
                              final files = await FilePicker.pickFiles(
                                type: FileType.image,
                              );
                              final path = files.firstOrNull?.path;
                              if (path != null) setS(() => picked = path);
                            },
                          ),
                          const SizedBox(height: 6),
                          if (shown != null)
                            GestureDetector(
                              onTap: () => setS(() {
                                picked = null;
                                clearCover = true;
                              }),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Label(
                                  _useInsideLabel,
                                  color: t.accentText,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            )
                          else
                            Text(
                              _insideHint,
                              style: AppType.footnote(color: t.textSecondary),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Label(_colourLabel),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in CollectionPalette.colors)
                      GestureDetector(
                        onTap: () {
                          haptic();
                          setS(() => color = c.toARGB32());
                        },
                        child: Container(
                          width: _swatchSize,
                          height: _swatchSize,
                          decoration: BoxDecoration(
                            color: c,
                            borderRadius: BorderRadius.circular(
                              Tokens.radiusControl,
                            ),
                            border: Border.all(
                              color: color == c.toARGB32()
                                  ? t.textPrimary
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: color == c.toARGB32()
                              ? Icon(
                                  AppIcons.check,
                                  size: 18,
                                  color: c.computeLuminance() > .5
                                      ? t.bg
                                      : t.onAccent,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  folder == null ? _createLabel : _saveLabel,
                  expand: true,
                  onTap: save,
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// Long-press menu for a collection row: edit name and colour, or delete (with confirmation).
Future<void> showFolderActions(
  BuildContext context,
  Folder folder, {
  VoidCallback? onDeleted,
}) => showSheet(
  context,
  scroll: false,
  builder: (ctx) {
    final t = Tokens.of(ctx);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(folder.name, style: AppType.title2(color: t.textPrimary)),
          const SizedBox(height: 16),
          SecondaryButton(
            label: _renameLabel,
            icon: AppIcons.edit,
            onPressed: () {
              Navigator.pop(ctx);
              showFolderEditor(context, folder: folder);
            },
          ),
          const SizedBox(height: 8),
          TextButtonX(
            label: _deleteLabel,
            icon: AppIcons.delete,
            color: t.error,
            onPressed: () async {
              final ok = await confirm(
                ctx,
                'Delete "${folder.name}"',
                'Holds ${folderContents(folder).toLowerCase()}. Nothing in it is deleted; only the collection goes, on every tab.',
              );
              if (!ok) return;
              Library.i.deleteFolder(folder);
              onDeleted?.call();
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  },
);

/// Collections screen (pushed, no tab bar): large title, Books | Audio | Podcasts, plain rows.
class FoldersScreen extends StatefulWidget {
  const FoldersScreen({super.key, this.kind = FolderKind.books});
  final FolderKind kind;

  @override
  State<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends State<FoldersScreen> {
  late FolderKind _currentKind = widget.kind;

  void _open(BuildContext context, {Folder? folder, String? smart}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            _FolderContents(kind: _currentKind, folder: folder, smart: smart),
      ),
    );
  }

  Future<void> _create(BuildContext context) => showFolderEditor(
    context,
    onCreated: (f) {
      if (context.mounted) _open(context, folder: f);
    },
  );

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_everything, Settings.i]),
      builder: (context, _) {
        final folders = Library.i.folders;
        final favs = _items(_currentKind).where((i) => i.favorite).length;

        ListRowX row({
          required Widget leading,
          required double leadingWidth,
          required String title,
          required String subtitle,
          required VoidCallback onTap,
          bool divider = true,
        }) => ListRowX(
          title: title,
          subtitle: subtitle,
          leading: leading,
          leadingWidth: leadingWidth,
          showDivider: divider,
          padding: const EdgeInsets.symmetric(vertical: 12),
          trailing: Icon(
            AppIcons.chevronRight,
            size: 20,
            color: t.textTertiary,
          ),
          onTap: onTap,
        );

        return LargeTitleScaffold(
          title: _screenTitle,
          actions: [
            IconCircleButton(
              icon: AppIcons.plus,
              color: t.accentText,
              tooltip: _newCollectionLabel,
              onPressed: () => _create(context),
            ),
          ],
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: SegmentedX<FolderKind>.builder(
                  items: const [
                    FolderKind.books,
                    FolderKind.audio,
                    FolderKind.podcasts,
                  ],
                  selected: _currentKind,
                  onSelected: (k) => setState(() => _currentKind = k),
                  labelBuilder: _kindLabel,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, _listBottomGap),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  row(
                    leading: _Dot(CollectionPalette.starGold),
                    leadingWidth: _dotSize,
                    title: _favouritesLabel,
                    subtitle: countOf(favs, _currentKind),
                    onTap: () => _open(context, smart: 'fav'),
                  ),
                  for (final f in folders)
                    GestureDetector(
                      key: ValueKey('collection_${f.id}'),
                      onLongPress: () {
                        haptic(true);
                        showFolderActions(context, f);
                      },
                      child: row(
                        leading: _Dot(Color(f.color)),
                        leadingWidth: _dotSize,
                        title: f.name,
                        subtitle: countOf(
                          folderCount(_currentKind, f.id),
                          _currentKind,
                        ),
                        onTap: () => _open(context, folder: f),
                      ),
                    ),
                  if (folders.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppIcons.folder,
                            size: 48,
                            color: t.textTertiary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _noCollectionsLabel,
                            style: AppType.headline(color: t.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Group your ${_currentKind.plural} any way you like.',
                            style: AppType.subhead(color: t.textSecondary),
                          ),
                          const SizedBox(height: 16),
                          PrimaryButton(
                            _newCollectionLabel,
                            icon: AppIcons.plus,
                            onTap: () => _create(context),
                          ),
                        ],
                      ),
                    ),
                  row(
                    leading: Icon(
                      AppIcons.folder,
                      size: 18,
                      color: t.textSecondary,
                    ),
                    leadingWidth: 18,
                    title: _unfiledLabel,
                    subtitle: countOf(unfiledCount(_currentKind), _currentKind),
                    onTap: () => _open(context, smart: 'none'),
                    divider: false,
                  ),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _dotSize,
    height: _dotSize,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}

/// What's in a collection (or a smart view like Favourites or Unfiled).
class _FolderContents extends StatefulWidget {
  const _FolderContents({required this.kind, this.folder, this.smart});
  final FolderKind kind;
  final Folder? folder;
  final String? smart;

  @override
  State<_FolderContents> createState() => _FolderContentsState();
}

class _FolderContentsState extends State<_FolderContents> {
  String get _title {
    if (widget.folder != null) return widget.folder!.name;
    return switch (widget.smart) {
      'fav' => _favouritesLabel,
      'none' => _unfiledItemsTitle,
      _ => _screenTitle,
    };
  }

  void _picker(BuildContext context, Folder folder) {
    showSheet(
      context,
      scroll: false,
      builder: (ctx) {
        final t = Tokens.of(ctx);
        var q = '';
        return StatefulBuilder(
          builder: (ctx, setS) {
            final all = _items(widget.kind);
            final filtered = q.isEmpty
                ? all
                : all
                      .where(
                        (i) =>
                            i.title.toLowerCase().contains(q) ||
                            i.subtitle.toLowerCase().contains(q),
                      )
                      .toList();
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Add to "${folder.name}"',
                          style: AppType.title2(color: t.textPrimary),
                        ),
                      ),
                      TextButtonX(
                        label: _doneLabel,
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SearchBox(
                    historyKey: 'collection-add',
                    onChanged: (v) => setS(() => q = v.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search your ${widget.kind.plural}',
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final it = filtered[i];
                        final on = it.folders.contains(folder.id);
                        return ListRowX(
                          title: it.title,
                          subtitle: it.subtitle,
                          leading: SizedBox(width: it.artWidth, child: it.art),
                          leadingWidth: it.artWidth,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          trailing: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              haptic();
                              it.toggle(folder.id);
                              setS(() {});
                            },
                            child: Container(
                              width: _checkSize,
                              height: _checkSize,
                              decoration: BoxDecoration(
                                color: on ? t.accent : t.raised,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                on ? AppIcons.check : AppIcons.plus,
                                size: 18,
                                color: on ? t.onAccent : t.textPrimary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final f = widget.folder;

    return ListenableBuilder(
      listenable: _everything,
      builder: (context, _) {
        final items = _items(widget.kind).where((i) {
          if (f != null) return i.folders.contains(f.id);
          if (widget.smart == 'fav') return i.favorite;
          if (widget.smart == 'none') {
            final live = {for (final fold in Library.i.folders) fold.id};
            return !i.folders.any(live.contains);
          }
          return true;
        }).toList();

        return LargeTitleScaffold(
          title: _title,
          actions: [
            if (f != null)
              IconCircleButton(
                icon: AppIcons.edit,
                tooltip: _editCollectionLabel,
                onPressed: () => showFolderEditor(context, folder: f),
              ),
            if (f != null)
              IconCircleButton(
                icon: AppIcons.plus,
                color: t.accentText,
                tooltip: 'Add ${widget.kind.plural}',
                onPressed: () => _picker(context, f),
              ),
          ],
          slivers: [
            if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.folderOpen,
                          size: 48,
                          color: t.textTertiary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _nothingHereLabel,
                          style: AppType.headline(color: t.textPrimary),
                        ),
                        if (f != null) ...[
                          const SizedBox(height: 14),
                          PrimaryButton(
                            'Add ${widget.kind.plural}',
                            icon: AppIcons.plus,
                            onTap: () => _picker(context, f),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, _listBottomGap),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, i) {
                    final it = items[i];
                    return ListRowX(
                      title: it.title,
                      subtitle: it.subtitle,
                      leading: SizedBox(width: it.artWidth, child: it.art),
                      leadingWidth: it.artWidth,
                      showDivider: i < items.length - 1,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      onTap: () => it.open(context),
                      trailing: f == null
                          ? null
                          : IconCircleButton(
                              icon: AppIcons.close,
                              tooltip: _removeTooltip,
                              iconSize: 18,
                              color: t.textSecondary,
                              onPressed: () => it.toggle(f.id),
                            ),
                    );
                  }, childCount: items.length),
                ),
              ),
          ],
        );
      },
    );
  }
}
