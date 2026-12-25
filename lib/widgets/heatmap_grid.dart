import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/glass.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../services/activity_stats.dart';

const _cellRadius = 3.0;
const _legendRadius = 2.5;
const _legendCell = 10.0;
const _cellGap = 4.0;
const _dayLabelWidth = 20.0;

/// A Sunday-first activity heatmap with a tap-to-select tooltip.
///
/// By default the title and legend sit inside the card. With [headerAboveCard]
/// the title and legend sit on the page above one soft card holding the grid.
class HeatmapGrid extends StatefulWidget {
  const HeatmapGrid({
    super.key,
    required this.contributions,
    this.title = 'Reading activity',
    this.onTapDay,
    this.trailingHeader,
    this.headerAboveCard = false,
  });

  /// Daily contributions (numWeeks × 7 days, Sunday-first).
  final List<DailyContribution> contributions;
  final String title;
  final ValueChanged<DailyContribution>? onTapDay;
  final Widget? trailingHeader;
  final bool headerAboveCard;

  @override
  State<HeatmapGrid> createState() => _HeatmapGridState();
}

class _HeatmapGridState extends State<HeatmapGrid> {
  DailyContribution? _selected;

  static const _dayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  Color _colorForLevel(int level, Tokens t) {
    return switch (level) {
      1 => t.heatmap1,
      2 => t.heatmap2,
      3 => t.heatmap3,
      4 => t.heatmap4,
      _ => t.heatmapEmpty,
    };
  }

  String _formatDate(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekdayStr = weekdays[d.weekday - 1];
    return '$weekdayStr, ${months[d.month - 1]} ${d.day}';
  }

  Widget _legend(Tokens t) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Less', style: AppType.caption(color: t.textSecondary)),
        const SizedBox(width: 6),
        for (var l = 0; l <= 4; l++) ...[
          Container(
            width: _legendCell,
            height: _legendCell,
            decoration: BoxDecoration(
              color: _colorForLevel(l, t),
              borderRadius: BorderRadius.circular(_legendRadius),
            ),
          ),
          const SizedBox(width: 3),
        ],
        const SizedBox(width: 3),
        Text('More', style: AppType.caption(color: t.textSecondary)),
      ],
    );
  }

  Widget _grid(Tokens t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final numWeeks = (widget.contributions.length / 7).floor().clamp(1, 100);
            final availableWidth = constraints.maxWidth - _dayLabelWidth;
            final cellSize = numWeeks <= 12
                ? ((availableWidth - ((numWeeks - 1) * _cellGap)) / numWeeks).clamp(10.0, 22.0)
                : 14.0;

            final gridColumns = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var col = 0; col < numWeeks; col++) ...[
                  Column(
                    children: [
                      for (var row = 0; row < 7; row++) ...[
                        _buildCell(
                          col: col,
                          row: row,
                          cellSize: cellSize,
                          t: t,
                        ),
                        if (row < 6) const SizedBox(height: _cellGap),
                      ],
                    ],
                  ),
                  if (col < numWeeks - 1) const SizedBox(width: _cellGap),
                ],
              ],
            );

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Row day labels, Sunday to Saturday.
                Column(
                  children: [
                    for (var r = 0; r < 7; r++)
                      Container(
                        height: cellSize,
                        margin: EdgeInsets.only(bottom: r < 6 ? _cellGap : 0),
                        alignment: Alignment.center,
                        child: Text(
                          _dayLabels[r],
                          style: AppType.caption(color: t.textTertiary),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: numWeeks <= 12
                      ? gridColumns
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          child: gridColumns,
                        ),
                ),
              ],
            );
          },
        ),
        if (_selected != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: t.raised,
              borderRadius: BorderRadius.circular(Tokens.radiusControl),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.calendar, size: 14, color: t.accentText),
                const SizedBox(width: 8),
                Text(
                  _formatDate(_selected!.date),
                  style: AppType.footnote(color: t.textPrimary).copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  _selected!.minutes > 0 ? '${_selected!.minutes} min read' : 'No reading recorded',
                  style: AppType.footnote(
                    color: _selected!.minutes > 0 ? t.accentText : t.textSecondary,
                  ).copyWith(
                    fontWeight: _selected!.minutes > 0 ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<Tokens>() ?? const Tokens();

    if (widget.headerAboveCard) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: AppType.title2(color: t.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _legend(t),
            ],
          ),
          const SizedBox(height: 12),
          GlassCard(
            radius: Tokens.radiusCard,
            padding: const EdgeInsets.all(16),
            child: _grid(t),
          ),
        ],
      );
    }

    return GlassCard(
      radius: Tokens.radiusCard,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: AppType.headline(color: t.textPrimary),
                ),
              ),
              if (widget.trailingHeader != null) widget.trailingHeader!,
            ],
          ),
          const SizedBox(height: 14),
          _grid(t),
          const SizedBox(height: 12),
          Align(alignment: Alignment.centerRight, child: _legend(t)),
        ],
      ),
    );
  }

  Widget _buildCell({
    required int col,
    required int row,
    required double cellSize,
    required Tokens t,
  }) {
    final index = (col * 7) + row;
    if (index >= widget.contributions.length) {
      return SizedBox(width: cellSize, height: cellSize);
    }
    final contrib = widget.contributions[index];
    final isSelected = _selected?.date == contrib.date;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selected = isSelected ? null : contrib;
        });
        widget.onTapDay?.call(contrib);
      },
      child: Container(
        width: cellSize,
        height: cellSize,
        decoration: BoxDecoration(
          color: _colorForLevel(contrib.level, t),
          borderRadius: BorderRadius.circular(_cellRadius),
          border: isSelected ? Border.all(color: t.textPrimary, width: 1.5) : null,
        ),
      ),
    );
  }
}
