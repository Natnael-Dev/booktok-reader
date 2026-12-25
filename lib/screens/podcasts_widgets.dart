import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/net_image.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';
import '../models/podcast.dart';
import '../services/fyp.dart';

/// Copy for the podcast tab widgets.
class _Copy {
  static const following = 'Following';
  static const follow = 'Follow';
  static const newEpisodes = 'New episodes';
  static const playLatest = 'Play latest episode';
  static const podcastFallback = 'Podcast';
  static const generalGenre = 'General';
  static const tuneTitle = 'Tune your feed';
  static const tuneSubtitle = 'Pick what you want to hear more of.';
  static const reset = 'Reset';
  static const done = 'Done';
}

String _durationLabel(int ms) {
  if (ms <= 0) return '';
  return '${(ms / 60000).round()} min';
}

/// Square show or episode artwork with a radio glyph while loading or when missing.
class ShowArtwork extends StatelessWidget {
  const ShowArtwork({super.key, required this.url, required this.size, this.radius = Tokens.radiusControl});

  final String? url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final fallback = ColoredBox(
      color: t.raised,
      child: Center(child: Icon(LucideIcons.radio, size: size * 0.4, color: t.textTertiary)),
    );
    return SizedBox.square(
      dimension: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: url == null ? fallback : NetImage(url!, fallback: fallback),
      ),
    );
  }
}

/// Following rail: 72 dp artwork with a two-line name. Tap opens the show.
class FollowingShowsRail extends StatelessWidget {
  const FollowingShowsRail({
    super.key,
    required this.shows,
    required this.onOpenShow,
    this.onLongPressShow,
  });

  final List<Podcast> shows;
  final ValueChanged<Podcast> onOpenShow;
  final ValueChanged<Podcast>? onLongPressShow;

  static const double _artSize = 72;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    if (shows.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(_Copy.following, style: AppType.title2(color: t.textPrimary)),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final show in shows)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onOpenShow(show),
                    onLongPress: onLongPressShow == null ? null : () => onLongPressShow!(show),
                    child: SizedBox(
                      width: _artSize,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShowArtwork(url: show.imageUrl, size: _artSize),
                          const SizedBox(height: 6),
                          Text(
                            show.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.footnote(color: t.textPrimary).copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// New episodes: up to two plain rows with a 48 dp cover, two-line title, show, duration and play.
class NewEpisodesSection extends StatelessWidget {
  const NewEpisodesSection({
    super.key,
    required this.episodes,
    required this.onPlay,
    required this.onOpenEpisode,
  });

  final List<Episode> episodes;
  final ValueChanged<Episode> onPlay;
  final ValueChanged<Episode> onOpenEpisode;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final displayEpisodes = episodes.take(2).toList();
    if (displayEpisodes.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(_Copy.newEpisodes, style: AppType.title2(color: t.textPrimary)),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              for (var i = 0; i < displayEpisodes.length; i++) ...[
                if (i > 0) Divider(height: 1, thickness: 1, color: t.line, indent: 60),
                _EpisodeRow(
                  episode: displayEpisodes[i],
                  onPlay: () => onPlay(displayEpisodes[i]),
                  onOpen: () => onOpenEpisode(displayEpisodes[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({required this.episode, required this.onPlay, required this.onOpen});

  final Episode episode;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final duration = _durationLabel(episode.durationMs);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onOpen,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: [
            ShowArtwork(url: episode.art, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    episode.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.callout(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          episode.podcastTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.subhead(color: t.textSecondary),
                        ),
                      ),
                      if (duration.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Text(duration, style: AppType.subhead(color: t.textSecondary)),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: _Copy.playLatest,
              child: SizedBox(
                width: 44,
                height: 44,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onPlay,
                  child: Center(child: Icon(LucideIcons.play, size: 22, color: t.textPrimary)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// For You row: 56 dp cover, title, show, topic pill, Follow pill and a play button.
/// Follow toggles optimistically; the pill and topic share one line that shrinks instead of overflowing.
class FypFeedCard extends StatefulWidget {
  const FypFeedCard({
    super.key,
    required this.hit,
    required this.isFollowing,
    required this.onToggleFollow,
    required this.onPlayLatest,
    required this.onTap,
  });

  final PodcastHit hit;
  final bool isFollowing;
  final VoidCallback onToggleFollow;
  final VoidCallback onPlayLatest;
  final VoidCallback onTap;

  @override
  State<FypFeedCard> createState() => _FypFeedCardState();
}

class _FypFeedCardState extends State<FypFeedCard> {
  late bool _following;

  @override
  void initState() {
    super.initState();
    _following = widget.isFollowing;
  }

  @override
  void didUpdateWidget(FypFeedCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFollowing != widget.isFollowing) {
      _following = widget.isFollowing;
    }
  }

  void _toggleFollow() {
    setState(() => _following = !_following);
    widget.onToggleFollow();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final author = widget.hit.author.isNotEmpty ? widget.hit.author : _Copy.podcastFallback;
    final genre = widget.hit.genre.isNotEmpty ? widget.hit.genre : _Copy.generalGenre;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            ShowArtwork(url: widget.hit.artwork, size: 56),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.hit.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.callout(color: t.textPrimary).copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.subhead(color: t.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Flexible(child: _TopicPill(label: genre)),
                      const SizedBox(width: 8),
                      _FollowPill(following: _following, onTap: _toggleFollow),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Semantics(
              button: true,
              label: _Copy.playLatest,
              child: SizedBox(
                width: 44,
                height: 44,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onPlayLatest,
                  child: Center(child: Icon(LucideIcons.play, size: 22, color: t.textPrimary)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicPill extends StatelessWidget {
  const _TopicPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: t.raised, borderRadius: BorderRadius.circular(Tokens.radiusPill)),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppType.footnote(color: t.accentText),
      ),
    );
  }
}

/// Blue Follow pill, or a secondary Following pill with a check. Tap target is 44 dp tall.
class _FollowPill extends StatelessWidget {
  const _FollowPill({required this.following, required this.onTap});

  final bool following;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Semantics(
      button: true,
      selected: following,
      label: following ? _Copy.following : _Copy.follow,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Align(
            widthFactor: 1,
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: following ? t.raised : t.accent,
                borderRadius: BorderRadius.circular(Tokens.radiusPill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (following) ...[
                    Icon(LucideIcons.check, size: 14, color: t.textPrimary),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      following ? _Copy.following : _Copy.follow,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.footnote(color: following ? t.textPrimary : t.onAccent).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tune your feed: borderless topic chips in two columns and a blue Done pill.
/// Presented through showSheet, which supplies the handle and scrolling.
class TuneFeedSheet extends StatefulWidget {
  const TuneFeedSheet({
    super.key,
    required this.selectedTopics,
    required this.onApply,
  });

  final List<String> selectedTopics;
  final ValueChanged<List<String>> onApply;

  @override
  State<TuneFeedSheet> createState() => _TuneFeedSheetState();
}

class _TuneFeedSheetState extends State<TuneFeedSheet> {
  late final Set<String> _topics;

  @override
  void initState() {
    super.initState();
    _topics = widget.selectedTopics.toSet();
  }

  void _toggle(String genre) {
    setState(() {
      if (_topics.contains(genre)) {
        _topics.remove(genre);
      } else {
        _topics.add(genre);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final availableGenres = canonicalGenres.keys.toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(_Copy.tuneTitle, style: AppType.title2(color: t.textPrimary))),
              TextButton(
                onPressed: () => setState(() => _topics.clear()),
                child: Text(_Copy.reset, style: AppType.callout(color: t.accentText)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(_Copy.tuneSubtitle, style: AppType.subhead(color: t.textSecondary)),
          const SizedBox(height: 20),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 340),
            child: SingleChildScrollView(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final chipWidth = (constraints.maxWidth - 10) / 2;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final genre in availableGenres)
                        SizedBox(
                          width: chipWidth,
                          child: AppChip(
                            label: genre,
                            selected: _topics.contains(genre),
                            icon: _topics.contains(genre) ? LucideIcons.check : null,
                            onSelected: (_) => _toggle(genre),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            _Copy.done,
            expand: true,
            onTap: () {
              widget.onApply(_topics.toList());
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}
