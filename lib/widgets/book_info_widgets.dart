import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/motion.dart';
import '../core/net_image.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/book.dart';

/// Corner radius of the cover on book info pages (not a shared token).
const double kBookCoverRadius = 10;

/// Hero cover size on book info pages: 160 wide at 2:3.
const double kBookCoverWidth = 160;
const double kBookCoverHeight = 240;

/// A catalogue cover from the network (cached on disk), or a generated one.
class NetCover extends StatelessWidget {
  const NetCover({super.key, required this.url, required this.title, this.shadow = false});
  final String? url;
  final String title;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final fallback = GeneratedCover(Book(id: title, title: title, format: BookFormat.epub, path: ''));
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: shadow
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  )
                ]
              : null,
        ),
        child: url == null ? fallback : NetImage(url!, fallback: fallback),
      ),
    );
  }
}

/// Hero of a book page: the cover over a blurred copy of itself that fades
/// into black by 55% of the height, then the title and author, centred.
class BookHeroArtwork extends StatelessWidget {
  const BookHeroArtwork({
    super.key,
    required this.title,
    required this.author,
    this.coverPath,
    this.coverUrl,
    this.book,
  });

  final String title;
  final String author;
  final String? coverPath;
  final String? coverUrl;
  final Book? book;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final hasUrl = coverUrl != null && coverUrl!.isNotEmpty;
    final fallback = GeneratedCover(Book(id: title, title: title, format: BookFormat.epub, path: '', author: author));

    final Widget cover;
    if (hasUrl) {
      cover = NetImage(coverUrl!, fallback: fallback);
    } else if (book != null) {
      cover = Cover(book!);
    } else {
      cover = fallback;
    }

    // Clears the transparent app bar (status bar plus toolbar).
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight + 8;

    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: _BookBackdrop(url: coverUrl, path: coverPath)),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, top, 20, 16),
          child: Column(
            children: [
              Container(
                width: kBookCoverWidth,
                height: kBookCoverHeight,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(kBookCoverRadius),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: cover,
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppType.title2(color: t.textPrimary).copyWith(fontWeight: FontWeight.w700, height: 1.2),
              ),
              if (author.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  author,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: t.textSecondary, height: 1.3),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The cover, blurred (sigma 40) at 35% over black, fading to black by 55%.
class _BookBackdrop extends StatelessWidget {
  const _BookBackdrop({this.url, this.path});
  final String? url;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final Widget image;
    if (url != null && url!.isNotEmpty) {
      image = NetImage(url!, fit: BoxFit.cover);
    } else if (path != null && path!.isNotEmpty) {
      image = Image.file(File(path!), fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const SizedBox());
    } else {
      image = const SizedBox();
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: t.bg),
        Opacity(
          opacity: 0.35,
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 40, sigmaY: 40, tileMode: ui.TileMode.clamp),
            child: image,
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [t.bg.withValues(alpha: 0), t.bg],
              stops: const [0.0, 0.55],
            ),
          ),
        ),
      ],
    );
  }
}

/// Metadata pills: borderless, fill `raised`, centred and wrapping.
class BookMetadataPills extends StatelessWidget {
  const BookMetadataPills({super.key, required this.pills});

  final List<String> pills;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final valid = pills.where((p) => p.trim().isNotEmpty).toList();
    if (valid.isEmpty) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final pill in valid)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: t.raised,
                borderRadius: BorderRadius.circular(Tokens.radiusPill),
              ),
              child: Text(
                pill,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: t.textPrimary),
              ),
            ),
        ],
      ),
    );
  }
}

/// Actions: row 1 is the primary pill plus the AI button; row 2 is Notes
/// plus the "..." button. Save, rating and the rest live in the More sheet.
class BookActionBar extends StatelessWidget {
  const BookActionBar({
    super.key,
    required this.primaryLabel,
    this.primaryIcon = LucideIcons.bookOpen,
    required this.onPrimaryTap,
    required this.onAskAiTap,
    required this.onNotesTap,
    required this.onMoreTap,
  });

  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onPrimaryTap;
  final VoidCallback onAskAiTap;
  final VoidCallback onNotesTap;
  final VoidCallback onMoreTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _PressablePill(label: primaryLabel, icon: primaryIcon, onTap: onPrimaryTap, filled: true),
              ),
              const SizedBox(width: 10),
              _RoundActionButton(icon: LucideIcons.sparkles, color: t.accentText, tooltip: 'Ask AI', onTap: onAskAiTap),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PressablePill(label: 'Notes', icon: LucideIcons.penLine, onTap: onNotesTap),
              ),
              const SizedBox(width: 10),
              _RoundActionButton(icon: LucideIcons.ellipsis, color: t.textPrimary, tooltip: 'More options', onTap: onMoreTap),
            ],
          ),
        ],
      ),
    );
  }
}

/// A blue (filled) or raised (secondary) pill, 50 dp high, that scales to 0.97
/// and darkens while pressed.
class _PressablePill extends StatefulWidget {
  const _PressablePill({required this.label, required this.onTap, this.icon, this.filled = false});

  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  State<_PressablePill> createState() => _PressablePillState();
}

class _PressablePillState extends State<_PressablePill> {
  bool _down = false;

  void _setDown(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final reduce = AppMotion.reduceMotion(context);
    final duration = reduce ? Duration.zero : AppMotion.press;
    final fill = widget.filled
        ? (_down ? t.accentPressed : t.accent)
        : (_down ? t.thumb : t.raised);
    final fg = widget.filled ? t.onAccent : t.textPrimary;

    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setDown(true),
        onTapUp: (_) => _setDown(false),
        onTapCancel: () => _setDown(false),
        onTap: () {
          haptic();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _down ? AppMotion.pressScale : 1,
          duration: duration,
          curve: AppMotion.easeOut,
          child: AnimatedContainer(
            duration: duration,
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(Tokens.radiusPill)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 20, color: fg),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A 50 dp round icon button filled `raised`.
class _RoundActionButton extends StatelessWidget {
  const _RoundActionButton({required this.icon, required this.color, required this.tooltip, required this.onTap});

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      onTap: onTap,
      child: Tooltip(
        message: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            haptic();
            onTap();
          },
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(color: t.raised, shape: BoxShape.circle),
            child: Icon(icon, size: 22, color: color),
          ),
        ),
      ),
    );
  }
}

/// Back, share and open-in-browser buttons over a cover: a 36 dp glass disc
/// inside a 44 dp touch target.
class BookGlassIconButton extends StatelessWidget {
  const BookGlassIconButton({super.key, required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      onTap: onTap,
      child: Tooltip(
        message: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            haptic();
            onTap();
          },
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: ClipOval(
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    color: t.bg.withValues(alpha: 0.45),
                    child: Icon(icon, size: 20, color: t.textPrimary),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A soft card: fill `surface`, radius 20, no outline.
class BookSurfaceCard extends StatelessWidget {
  const BookSurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: t.surface, borderRadius: BorderRadius.circular(Tokens.radiusCard)),
      child: child,
    );
  }
}

/// Abstract with a 4-line collapsible body. Empty text reads
/// "No description available".
class BookAbstractSection extends StatelessWidget {
  const BookAbstractSection({
    super.key,
    required this.description,
  });

  final String description;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final text = description.trim();
    final style = TextStyle(fontSize: 15, height: 1.45, color: t.textSecondary);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Abstract',
            style: AppType.title2(color: t.textPrimary).copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (text.isEmpty)
            Text('No description available', style: style)
          else
            CollapsibleText(text, lines: 4, style: style),
        ],
      ),
    );
  }
}
