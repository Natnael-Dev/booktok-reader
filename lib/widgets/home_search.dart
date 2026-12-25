import 'package:material_ui/material_ui.dart';

import '../core/glass.dart';
import '../core/icons.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/audiobook.dart';
import '../models/book.dart';
import '../services/audio.dart';
import '../services/library.dart';

const _searchTooltip = 'Search library';
const _closeSearchTooltip = 'Close search';
const _searchFieldWidth = 200.0;
const _searchFieldHeight = 44.0;
const _overlayMaxHeight = 380.0;
const _rowLimit = 4;
const _hintText = 'Search your library...';
const _emptyText = 'No matching books or audiobooks';
const _booksHeading = 'Books';
const _audioHeading = 'Audio';
const _unknownAuthor = 'Unknown author';

/// Search expander for the Home header. Collapsed it is a bare icon.
class HomeSearchField extends StatefulWidget {
  const HomeSearchField({
    super.key,
    required this.onQueryChanged,
    required this.onExpandedChanged,
    this.initialExpanded = false,
  });

  final ValueChanged<String> onQueryChanged;
  final ValueChanged<bool> onExpandedChanged;
  final bool initialExpanded;

  @override
  State<HomeSearchField> createState() => _HomeSearchFieldState();
}

class _HomeSearchFieldState extends State<HomeSearchField> {
  late bool _expanded;
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _expanded = widget.initialExpanded;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _expand() {
    setState(() => _expanded = true);
    widget.onExpandedChanged(true);
    _focusNode.requestFocus();
  }

  void _collapse() {
    _controller.clear();
    widget.onQueryChanged('');
    setState(() => _expanded = false);
    widget.onExpandedChanged(false);
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<Tokens>() ?? const Tokens();

    if (!_expanded) {
      return IconCircleButton(
        key: const Key('home_search_expand_button'),
        tooltip: _searchTooltip,
        onPressed: _expand,
        icon: AppIcons.search,
      );
    }

    return Container(
      width: _searchFieldWidth,
      height: _searchFieldHeight,
      decoration: BoxDecoration(
        color: t.raised,
        borderRadius: BorderRadius.circular(Tokens.radiusPill),
      ),
      padding: const EdgeInsets.only(left: 14),
      child: Row(
        children: [
          Icon(AppIcons.search, size: 16, color: t.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              style: AppType.callout(color: t.textPrimary),
              decoration: InputDecoration(
                hintText: _hintText,
                hintStyle: AppType.callout(color: t.textTertiary),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: widget.onQueryChanged,
            ),
          ),
          IconCircleButton(
            key: const Key('home_search_close_button'),
            tooltip: _closeSearchTooltip,
            icon: AppIcons.close,
            iconSize: 16,
            color: t.textSecondary,
            onPressed: _collapse,
          ),
        ],
      ),
    );
  }
}

/// Results for a Home search: library matches first, then a "Search online" row.
class HomeSearchResultsOverlay extends StatelessWidget {
  const HomeSearchResultsOverlay({
    super.key,
    required this.query,
    required this.onSelectBook,
    required this.onSelectAudiobook,
    required this.onDismiss,
    this.onSearchOnline,
  });

  final String query;
  final ValueChanged<Book> onSelectBook;
  final ValueChanged<Audiobook> onSelectAudiobook;
  final VoidCallback onDismiss;
  final ValueChanged<String>? onSearchOnline;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<Tokens>() ?? const Tokens();
    final q = query.trim().toLowerCase();

    if (q.isEmpty) return const SizedBox.shrink();

    final books = Library.i.books.where((b) {
      return b.title.toLowerCase().contains(q) || b.author.toLowerCase().contains(q);
    }).toList();

    final audiobooks = AudioLibrary.i.books.where((a) {
      return a.title.toLowerCase().contains(q) || a.author.toLowerCase().contains(q);
    }).toList();

    final titleStyle = AppType.callout(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600);
    final subtitleStyle = AppType.footnote(color: t.textSecondary);
    final headingStyle = AppType.footnote(color: t.textSecondary).copyWith(fontWeight: FontWeight.w600);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      constraints: const BoxConstraints(maxHeight: _overlayMaxHeight),
      child: GlassFloat(
        radius: Tokens.radiusCard,
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            shrinkWrap: true,
            children: [
              if (books.isEmpty && audiobooks.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Text(_emptyText, style: AppType.callout(color: t.textSecondary)),
                  ),
                ),
              if (books.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(_booksHeading, style: headingStyle),
                ),
                for (final b in books.take(_rowLimit))
                  ListTile(
                    dense: true,
                    leading: Icon(AppIcons.bookOpen, size: 18, color: t.textPrimary),
                    title: Text(b.title, style: titleStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      b.author.isNotEmpty ? b.author : _unknownAuthor,
                      style: subtitleStyle,
                      maxLines: 1,
                    ),
                    onTap: () {
                      onDismiss();
                      onSelectBook(b);
                    },
                  ),
              ],
              if (audiobooks.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(_audioHeading, style: headingStyle),
                ),
                for (final a in audiobooks.take(_rowLimit))
                  ListTile(
                    dense: true,
                    leading: Icon(AppIcons.audio, size: 18, color: t.textPrimary),
                    title: Text(a.title, style: titleStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      a.author.isNotEmpty ? a.author : _unknownAuthor,
                      style: subtitleStyle,
                      maxLines: 1,
                    ),
                    onTap: () {
                      onDismiss();
                      onSelectAudiobook(a);
                    },
                  ),
              ],
              Divider(height: 1, color: t.line),
              ListTile(
                dense: true,
                leading: Icon(AppIcons.search, size: 18, color: t.accentText),
                title: Text(
                  'Search online for "$query"',
                  style: titleStyle.copyWith(color: t.accentText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Icon(AppIcons.chevronRight, size: 14, color: t.accentText),
                onTap: () {
                  onDismiss();
                  onSearchOnline?.call(query);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
