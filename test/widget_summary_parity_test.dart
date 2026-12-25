import 'package:booktok/core/settings.dart';
import 'package:booktok/models/annotations.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/services/stat_widgets.dart';
import 'package:booktok/services/stats_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Library.i.sessions.clear();
  });
  test('widget and Stats share totals and surviving streak for every scope', () {
    final now = DateTime(2026, 11, 30, 12);
    for (final mode in ['scroll', 'audiobook', 'podcast', 'radio']) {
      Library.i.sessions.addAll([
        ReadingSession(bookId: mode, start: DateTime(2026, 11, 30, 10), seconds: 10, mode: mode),
        ReadingSession(bookId: mode, start: DateTime(2026, 11, 29, 10), seconds: 120, mode: mode),
      ]);
    }
    final widget = WidgetData.current(now);
    for (final scope in widgetKinds) {
      final stats = StatsSummary.compute(sessions: Library.i.sessions, books: [], audiobooks: [],
        podcasts: [], podcastStates: {}, scope: scope == 'audio' ? 'audiobooks' : scope, now: now);
      expect(stats.currentStreak, 1, reason: 'Less than a minute today preserves yesterday’s streak');
      expect(widget.of(scope).today, stats.todaySeconds);
      expect(widget.of(scope).week, stats.weekSeconds);
      expect(widget.of(scope).total, stats.totalSeconds);
      expect(widget.of(scope).streak, stats.currentStreak);
    }
  });
  test('legacy widget appearance maps to a preset without rewriting saved JSON', () {
    final legacy = <String, dynamic>{'background': 0xFFF4F2ED, 'font': 'Literata',
      'accent': 0xFFFF5A1F, 'radius': 8.0};
    Settings.i.setWidgetStyle('books', legacy);
    final mapped = WidgetStyle.of('books');
    expect(mapped.font, 'Inter');
    expect(mapped.bg, WidgetStyle.preset('light').bg);
    expect(mapped.signal, WidgetStyle.preset('light').signal);
    expect(mapped.radius, 28);
    expect(Settings.i.widgetStyle('books'), legacy);
  });
}
