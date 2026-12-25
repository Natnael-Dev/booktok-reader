import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../services/library.dart';
import '../screens/folders_screen.dart';

abstract final class _FilterCopy {
  static const title = 'Filter & Search';
  static const reset = 'Reset';
  static const searchHint = 'Search title or author';
  static const clearSearch = 'Clear search';
  static const status = 'Status';
  static const format = 'Format';
  static const collection = 'Collection';
  static const all = 'All';
  static const favourites = 'Favourites only';
  static const cancel = 'Cancel';
  static const apply = 'Apply';
}

class LibraryFilterState {
  LibraryFilterState({
    this.searchQuery = '',
    this.status = 'all',
    this.format = 'all',
    this.favouritesOnly = false,
    this.folderId = 'all',
  });

  String searchQuery;
  String status; // 'all', 'reading', 'unread', 'finished'
  String format; // 'all', 'epub', 'pdf', 'docx', 'audio'
  bool favouritesOnly;
  String folderId; // 'all' or a collection id

  bool get isActive =>
      searchQuery.isNotEmpty ||
      status != 'all' ||
      format != 'all' ||
      favouritesOnly ||
      folderId != 'all';

  /// Clears the collection filter when that collection no longer exists.
  void dropFolderIfMissing(Iterable<String> existingIds) {
    if (folderId != 'all' && !existingIds.contains(folderId)) folderId = 'all';
  }

  void clear() {
    searchQuery = '';
    status = 'all';
    format = 'all';
    favouritesOnly = false;
    folderId = 'all';
  }

  LibraryFilterState copy() => LibraryFilterState(
    searchQuery: searchQuery,
    status: status,
    format: format,
    favouritesOnly: favouritesOnly,
    folderId: folderId,
  );
}

class LibraryFilterSheet extends StatefulWidget {
  const LibraryFilterSheet({
    super.key,
    required this.initialFilter,
    required this.onApply,
  });

  final LibraryFilterState initialFilter;
  final ValueChanged<LibraryFilterState> onApply;

  static Future<void> show(
    BuildContext context, {
    required LibraryFilterState currentFilter,
    required ValueChanged<LibraryFilterState> onApply,
  }) {
    return showSheet(
      context,
      maxHeight: 0.85,
      scroll: true,
      builder: (ctx) =>
          LibraryFilterSheet(initialFilter: currentFilter, onApply: onApply),
    );
  }

  @override
  State<LibraryFilterSheet> createState() => _LibraryFilterSheetState();
}

class _LibraryFilterSheetState extends State<LibraryFilterSheet> {
  late LibraryFilterState _state;
  late TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _state = widget.initialFilter.copy();
    _searchCtrl = TextEditingController(text: _state.searchQuery);
    Library.i.addListener(_onLibraryChanged);
  }

  void _onLibraryChanged() {
    _state.dropFolderIfMissing(Library.i.folders.map((f) => f.id));
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    Library.i.removeListener(_onLibraryChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final folders = Library.i.folders;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _FilterCopy.title,
                style: AppType.title2(color: t.textPrimary),
              ),
              if (_state.isActive)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    setState(() {
                      _state.clear();
                      _searchCtrl.clear();
                    });
                  },
                  child: SizedBox(
                    height: 44,
                    child: Center(
                      child: Text(
                        _FilterCopy.reset,
                        style: AppType.body(color: t.accentText),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: t.raised,
              borderRadius: BorderRadius.circular(Tokens.radiusControl),
            ),
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              children: [
                Icon(LucideIcons.search, size: 18, color: t.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    style: AppType.body(color: t.textPrimary),
                    decoration: InputDecoration(
                      hintText: _FilterCopy.searchHint,
                      hintStyle: AppType.body(color: t.textTertiary),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onChanged: (v) =>
                        setState(() => _state.searchQuery = v.trim()),
                  ),
                ),
                if (_searchCtrl.text.isNotEmpty)
                  IconCircleButton(
                    icon: LucideIcons.x,
                    tooltip: _FilterCopy.clearSearch,
                    iconSize: 16,
                    color: t.textSecondary,
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _state.searchQuery = '');
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _FilterCopy.status,
            style: AppType.caption(color: t.textSecondary),
          ),
          const SizedBox(height: 10),
          SegmentedX<String>(
            values: const ['all', 'reading', 'unread', 'finished'],
            labels: const ['All', 'Reading', 'Unread', 'Finished'],
            value: _state.status,
            onChanged: (v) => setState(() => _state.status = v),
          ),
          const SizedBox(height: 20),
          Text(
            _FilterCopy.format,
            style: AppType.caption(color: t.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (value, label) in const [
                ('all', 'All'),
                ('epub', 'EPUB'),
                ('pdf', 'PDF'),
                ('docx', 'DOCX'),
                ('audio', 'Audio'),
              ])
                AppChip(
                  label: label,
                  selected: _state.format == value,
                  onSelected: (_) => setState(() => _state.format = value),
                ),
            ],
          ),
          if (folders.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              _FilterCopy.collection,
              style: AppType.caption(color: t.textSecondary),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppChip(
                  label: _FilterCopy.all,
                  selected: _state.folderId == 'all',
                  onSelected: (_) => setState(() => _state.folderId = 'all'),
                ),
                for (final f in folders)
                  // Long press opens the collection actions (rename and delete), as the old chip did.
                  GestureDetector(
                    onLongPress: () => showFolderActions(
                      context,
                      f,
                      onDeleted: () => setState(() {
                        if (_state.folderId == f.id) _state.folderId = 'all';
                      }),
                    ),
                    child: AppChip(
                      label: f.name,
                      selected: _state.folderId == f.id,
                      onSelected: (_) => setState(() => _state.folderId = f.id),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () =>
                setState(() => _state.favouritesOnly = !_state.favouritesOnly),
            behavior: HitTestBehavior.opaque,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(Tokens.radiusControl),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.star,
                    size: 18,
                    color: _state.favouritesOnly ? t.warning : t.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _FilterCopy.favourites,
                      style: AppType.body(color: t.textPrimary),
                    ),
                  ),
                  if (_state.favouritesOnly)
                    Icon(LucideIcons.check, size: 18, color: t.accentText),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: _FilterCopy.cancel,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  _FilterCopy.apply,
                  onTap: () {
                    _state.searchQuery = _searchCtrl.text.trim();
                    widget.onApply(_state);
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
