import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/settings.dart';
import '../core/theme.dart';
import '../core/type.dart';
import '../core/ui.dart';

const _sheetTitle = 'Your goals';
const _stepperSize = 44.0;

Future<void> showGoals(BuildContext context, {String? only}) {
  return showSheet(
    context,
    builder: (ctx) => GoalsSheet(only: only),
  );
}

class GoalsSheet extends StatefulWidget {
  const GoalsSheet({super.key, this.only});
  final String? only;

  @override
  State<GoalsSheet> createState() => _GoalsSheetState();
}

class _GoalsSheetState extends State<GoalsSheet> {
  late int _dailyMinutes = Settings.i.dailyGoalMinutes;
  late int _yearlyBooks = Settings.i.yearlyGoalBooks;
  late int _yearlyAudiobooks = Settings.i.yearlyGoalAudiobooks;
  late int _weeklyEpisodes = Settings.i.weeklyGoalEpisodes;

  void _adjustDaily(int delta) {
    haptic();
    setState(() {
      _dailyMinutes = (_dailyMinutes + delta).clamp(5, 300);
      Settings.i.dailyGoalMinutes = _dailyMinutes;
    });
  }

  void _adjustYearlyBooks(int delta) {
    haptic();
    setState(() {
      _yearlyBooks = (_yearlyBooks + delta).clamp(1, 200);
      Settings.i.yearlyGoalBooks = _yearlyBooks;
    });
  }

  void _adjustYearlyAudiobooks(int delta) {
    haptic();
    setState(() {
      _yearlyAudiobooks = (_yearlyAudiobooks + delta).clamp(1, 100);
      Settings.i.yearlyGoalAudiobooks = _yearlyAudiobooks;
    });
  }

  void _adjustWeeklyEpisodes(int delta) {
    haptic();
    setState(() {
      _weeklyEpisodes = (_weeklyEpisodes + delta).clamp(1, 50);
      Settings.i.weeklyGoalEpisodes = _weeklyEpisodes;
    });
  }

  Widget _goalRow({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String value,
    required String unit,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    final t = Tokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: AppType.headline(color: t.textPrimary)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppType.footnote(color: t.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _StepButton(icon: LucideIcons.minus, tooltip: 'Decrease $title', onPressed: onMinus),
          Container(
            constraints: const BoxConstraints(minWidth: 72),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              unit.isNotEmpty ? '$value $unit' : value,
              style: AppType.headline(color: t.accentText).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              textAlign: TextAlign.center,
            ),
          ),
          _StepButton(icon: LucideIcons.plus, tooltip: 'Increase $title', onPressed: onPlus),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final showDaily = widget.only == null || widget.only == 'daily';
    final showYearlyBooks = widget.only == null || widget.only == 'books' || widget.only == 'yearly';
    final showYearlyAudiobooks = widget.only == null || widget.only == 'audio' || widget.only == 'audiobooks';
    final showWeeklyEpisodes = widget.only == null || widget.only == 'podcasts' || widget.only == 'episodes';

    final rows = <Widget>[
      if (showDaily)
        _goalRow(
          context: context,
          title: 'Daily time',
          subtitle: 'Reading and listening both count.',
          value: '$_dailyMinutes',
          unit: 'min',
          onMinus: () => _adjustDaily(-5),
          onPlus: () => _adjustDaily(5),
        ),
      if (showYearlyBooks)
        _goalRow(
          context: context,
          title: 'Books a year',
          subtitle: 'Based on 2 books per month.',
          value: '$_yearlyBooks',
          unit: 'books',
          onMinus: () => _adjustYearlyBooks(-1),
          onPlus: () => _adjustYearlyBooks(1),
        ),
      if (showYearlyAudiobooks)
        _goalRow(
          context: context,
          title: 'Audiobooks a year',
          subtitle: '1 audiobook per month.',
          value: '$_yearlyAudiobooks',
          unit: 'audiobooks',
          onMinus: () => _adjustYearlyAudiobooks(-1),
          onPlus: () => _adjustYearlyAudiobooks(1),
        ),
      if (showWeeklyEpisodes)
        _goalRow(
          context: context,
          title: 'Episodes a week',
          subtitle: 'Weekday listening habit.',
          value: '$_weeklyEpisodes',
          unit: 'episodes',
          onMinus: () => _adjustWeeklyEpisodes(-1),
          onPlus: () => _adjustWeeklyEpisodes(1),
        ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 5,
                decoration: BoxDecoration(
                  color: t.textPrimary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(Tokens.radiusPill),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(_sheetTitle, style: AppType.title2(color: t.textPrimary).copyWith(fontSize: 20)),
            const SizedBox(height: 8),
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: t.line),
              rows[i],
            ],
            const SizedBox(height: 16),
            PrimaryButton(
              'Done',
              expand: true,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

/// A 44 dp round stepper button on the sheet's raised fill.
class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onPressed});
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      color: t.textPrimary,
      constraints: const BoxConstraints.tightFor(width: _stepperSize, height: _stepperSize),
      style: IconButton.styleFrom(
        backgroundColor: t.thumb,
        shape: const CircleBorder(),
        minimumSize: const Size(_stepperSize, _stepperSize),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

/// Legacy compatibility alias for settings_screen
class GoalControls extends StatelessWidget {
  const GoalControls({super.key});

  @override
  Widget build(BuildContext context) => const GoalsSheet();
}
