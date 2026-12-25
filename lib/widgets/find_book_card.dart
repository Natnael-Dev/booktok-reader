import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../core/type.dart';
import '../screens/book_info_screen.dart';
import '../services/metadata.dart';

const _coverRadius = 8.0;
const _badgeLabel = 'Free to read';

/// A shelf cover: 8 dp radius, title and author below, optional "Free to read"
/// pill on the bottom-left of the cover and a bookmark on saved covers.
class FindBookCard extends StatelessWidget {
  const FindBookCard({
    super.key,
    required this.book,
    this.width = 110,
    this.onTap,
    this.saved = false,
  });

  final BookInfo book;
  final double width;
  final VoidCallback? onTap;
  final bool saved;

  bool get isFree => book.downloadUrl != null || book.source == 'gutenberg';

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return GestureDetector(
      onTap: onTap ?? () => openBookInfo(context, book),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(_coverRadius),
                  child: SizedBox(
                    width: width,
                    height: width * 1.5,
                    child: NetCover(url: book.coverUrl, title: book.title),
                  ),
                ),
                if (isFree)
                  Positioned(
                    left: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: t.accent,
                        borderRadius: BorderRadius.circular(Tokens.radiusPill),
                      ),
                      child: Text(
                        _badgeLabel,
                        style: AppType.navLabel(color: Colors.white).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                if (saved)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Semantics(
                      label: 'Saved',
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: t.bg.withValues(alpha: 0.8),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(LucideIcons.bookmark, size: 16, color: t.accentText),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppType.callout(color: t.textPrimary).copyWith(
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              book.author.isNotEmpty ? book.author : 'Unknown Author',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.footnote(color: t.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
