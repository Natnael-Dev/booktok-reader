import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/core/ui.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/services/free_audio.dart';
import 'package:booktok/screens/audio_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
  });
  group('Audio Tab Deduplication & Helper Tests', () {
    test('deduplicateFreeAudiobooks merges duplicates by normalized title', () {
      final lv = [
        FreeAudiobook(source: 'librivox', key: '1', title: 'Dracula', author: 'Bram Stoker'),
        FreeAudiobook(source: 'librivox', key: '2', title: 'Frankenstein', author: 'Mary Shelley'),
      ];
      final ia = [
        FreeAudiobook(source: 'archive', key: 'a1', title: 'dracula!', author: 'Bram Stoker', coverUrl: 'https://cover.jpg'),
        FreeAudiobook(source: 'archive', key: 'a2', title: 'Moby Dick', author: 'Herman Melville'),
      ];

      final merged = deduplicateFreeAudiobooks(lv, ia);
      expect(merged.length, 3);
      final titles = merged.map((b) => b.title.toLowerCase()).toList();
      expect(titles.contains('dracula') || titles.contains('dracula!'), isTrue);
      expect(titles.contains('frankenstein'), isTrue);
      expect(titles.contains('moby dick'), isTrue);

      // Verify that the version with coverUrl was preferred for Dracula
      final dracula = merged.firstWhere((b) => b.title.toLowerCase().contains('dracula'));
      expect(dracula.coverUrl, 'https://cover.jpg');
    });

    test('formatAudioDuration formats seconds into hours and minutes', () {
      expect(formatAudioDuration(0), '0m');
      expect(formatAudioDuration(45 * 60), '45m');
      expect(formatAudioDuration(3600), '1h');
      expect(formatAudioDuration(3600 + 15 * 60), '1h 15m');
      expect(formatAudioDuration(24900), '6h 55m');
    });

    test('formatAudioProgressSubtitle computes percentage and remaining time', () {
      final notStarted = Audiobook(
        id: '1',
        title: 'Book 1',
        author: 'Author',
        tracks: [AudioTrack(title: 'T1', path: '/1.mp3', ms: 3600000)],
        positionMs: 0,
      );
      expect(formatAudioProgressSubtitle(notStarted), 'Not started · 1h');

      final finished = Audiobook(
        id: '2',
        title: 'Book 2',
        author: 'Author',
        tracks: [AudioTrack(title: 'T1', path: '/1.mp3', ms: 3600000)],
        positionMs: 3600000,
      );
      expect(formatAudioProgressSubtitle(finished), 'Finished');
    });
  });

  group('Audio Tab Widget Tests', () {
    testWidgets('EmptyAudioState renders headphones icon, copy, and buttons without mascot', (tester) async {
      bool addTapped = false;
      bool browseTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: Scaffold(
            body: EmptyAudioState(
              onAddFiles: () => addTapped = true,
              onBrowseFree: () => browseTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('No audio yet'), findsOneWidget);
      expect(find.text('Add audio files'), findsOneWidget);
      expect(find.text('Browse free audiobooks'), findsOneWidget);
      expect(find.byIcon(LucideIcons.headphones), findsOneWidget);

      // Verify zero image widgets (NO mascot)
      expect(find.byType(Image), findsNothing);

      await tester.tap(find.text('Add audio files'));
      expect(addTapped, isTrue);

      await tester.tap(find.text('Browse free audiobooks'));
      expect(browseTapped, isTrue);
    });

    testWidgets('MyAudioRow displays title, author, progress bar, and badge', (tester) async {
      final book = Audiobook(
        id: 'test-1',
        title: 'Moby Dick',
        author: 'Herman Melville',
        tracks: [AudioTrack(title: 'Chapter 1', path: '/local/track.mp3', ms: 1800000, url: 'https://example.com/track.mp3')],
        positionMs: 900000,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: Scaffold(
            body: MyAudioRow(
              book: book,
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.text('Moby Dick'), findsNWidgets(2));
      expect(find.text('Herman Melville'), findsOneWidget);
      expect(find.text('50% · 15m left'), findsOneWidget);
      expect(find.byIcon(LucideIcons.cloudCheck), findsOneWidget);
      expect(find.byType(LinearProgressX), findsOneWidget);
    });

    testWidgets('DiscoverRow renders metadata and chevron', (tester) async {
      final free = FreeAudiobook(
        source: 'librivox',
        key: 'free-1',
        title: 'Frankenstein',
        author: 'Mary Shelley',
        seconds: 7200,
        sections: 24,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.dark, Settings.i),
          home: Scaffold(
            body: DiscoverRow(
              book: free,
              isShelved: true,
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.text('Frankenstein'), findsNWidgets(2));
      expect(find.text('Mary Shelley'), findsOneWidget);
      expect(find.text('2h · 24 chapters · English · On shelf'), findsOneWidget);
      expect(find.byIcon(LucideIcons.chevronRight), findsOneWidget);
    });
  });
}
