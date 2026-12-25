import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/book.dart';
import '../services/library.dart';
import '../screens/marks.dart';
import '../screens/media_card.dart';
import '../screens/meta_search.dart';
import 'collection_palette.dart';

/// Opens the Notes sheet for a book.
Future<void> showBookNotesSheet(
  BuildContext context, {
  required String title,
  required String initialNotes,
  required ValueChanged<String> onSave,
}) {
  return showSheet(
    context,
    builder: (ctx) => _BookNotesSheetContent(
      title: title,
      initialNotes: initialNotes,
      onSave: onSave,
    ),
  );
}

class _BookNotesSheetContent extends StatefulWidget {
  const _BookNotesSheetContent({
    required this.title,
    required this.initialNotes,
    required this.onSave,
  });

  final String title;
  final String initialNotes;
  final ValueChanged<String> onSave;

  @override
  State<_BookNotesSheetContent> createState() => _BookNotesSheetContentState();
}

class _BookNotesSheetContentState extends State<_BookNotesSheetContent> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialNotes);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    widget.onSave(_controller.text.trim());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Notes',
                  style: AppType.title2(color: t.textPrimary).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: t.accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                ),
                child: Text('Save', style: TextStyle(color: t.onAccent, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            widget.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: t.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 8,
            minLines: 4,
            style: TextStyle(color: t.textPrimary, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'Add your thoughts, key insights, or quotes...',
              hintStyle: TextStyle(color: t.textTertiary),
              filled: true,
              fillColor: t.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Tokens.radiusControl),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Tokens.radiusControl),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Tokens.radiusControl),
                borderSide: BorderSide(color: t.accent, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the "..." More sheet for a library book.
Future<void> showBookMoreSheet(
  BuildContext context, {
  required Book book,
  VoidCallback? onDeleted,
}) {
  return showSheet(
    context,
    builder: (ctx) => _BookMoreSheetContent(book: book, onDeleted: onDeleted),
  );
}

class _BookMoreSheetContent extends StatelessWidget {
  const _BookMoreSheetContent({
    required this.book,
    this.onDeleted,
  });

  final Book book;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return ListenableBuilder(
      listenable: Library.i,
      builder: (ctx, _) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.title2(color: t.textPrimary).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: Icon(LucideIcons.x, size: 20, color: t.textPrimary),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Rating: five stars on the stored 0-5 scale; tap the current one to clear.
              SizedBox(
                height: 56,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Rating', style: TextStyle(color: t.textPrimary, fontSize: 16, fontWeight: FontWeight.w500)),
                    RatingBar(
                      value: book.rating,
                      size: 22,
                      onChanged: (val) {
                        book.rating = val;
                        Library.i.touch(book);
                      },
                    ),
                  ],
                ),
              ),
              _divider(t),

              // Reading status
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Reading status', style: TextStyle(color: t.textSecondary, fontSize: 13)),
                    const SizedBox(height: 8),
                    SegmentedX<ReadStatus>(
                      values: const [ReadStatus.unread, ReadStatus.reading, ReadStatus.finished],
                      labels: const ['Unread', 'Reading', 'Finished'],
                      value: book.status,
                      onChanged: (status) {
                        haptic();
                        book.status = status;
                        if (status == ReadStatus.finished) {
                          book.progress = 1.0;
                          book.finishedAt = DateTime.now();
                        }
                        Library.i.touch(book);
                      },
                    ),
                  ],
                ),
              ),
              _divider(t),

              _sheetActionItem(
                context,
                icon: book.favorite ? LucideIcons.starOff : LucideIcons.star,
                iconColor: book.favorite ? CollectionPalette.starGold : t.textPrimary,
                label: book.favorite ? 'Remove from favourites' : 'Mark as favourite',
                onTap: () {
                  book.favorite = !book.favorite;
                  Library.i.touch(book);
                  Navigator.pop(ctx);
                },
              ),
              _divider(t),
              _sheetActionItem(
                context,
                icon: LucideIcons.folderPlus,
                label: 'Add to collection',
                onTap: () {
                  Navigator.pop(ctx);
                  showFolderPicker(
                    context,
                    title: book.title,
                    selected: () => book.folderIds,
                    onToggle: (id) => Library.i.toggleFolder(book, Library.i.folders.firstWhere((f) => f.id == id)),
                  );
                },
              ),
              _divider(t),
              _sheetActionItem(
                context,
                icon: LucideIcons.search,
                label: 'Edit metadata & cover',
                onTap: () async {
                  Navigator.pop(ctx);
                  final selected = await showMetadataSearch(context, query: book.title, author: book.author, isbn: book.isbn);
                  if (selected != null) await Library.i.enrich(book, choice: selected);
                },
              ),
              _divider(t),
              _sheetActionItem(
                context,
                icon: LucideIcons.share2,
                label: 'Share card',
                onTap: () {
                  Navigator.pop(ctx);
                  showMediaCard(context, ShareItem.book(book));
                },
              ),
              _divider(t),
              _sheetActionItem(
                context,
                icon: LucideIcons.trash2,
                iconColor: t.error,
                label: 'Delete from library',
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await confirm(
                    context,
                    'Delete book',
                    'Remove "${book.title}" from your library? Its file and notes will be deleted.',
                  );
                  if (ok) {
                    await Library.i.remove(book);
                    onDeleted?.call();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _divider(Tokens t) => Divider(height: 1, thickness: 1, color: t.line);

  Widget _sheetActionItem(
    BuildContext context, {
    required IconData icon,
    Color? iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    final t = Tokens.of(context);
    return ListTile(
      minTileHeight: 56,
      leading: Icon(icon, color: iconColor ?? t.textPrimary, size: 20),
      title: Text(label, style: TextStyle(color: iconColor ?? t.textPrimary, fontSize: 16)),
      contentPadding: EdgeInsets.zero,
      onTap: () {
        haptic();
        onTap();
      },
    );
  }
}
