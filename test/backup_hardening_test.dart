import 'dart:convert';
import 'dart:io';

import 'package:booktok/core/settings.dart';
import 'package:booktok/models/annotations.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/models/podcast.dart';
import 'package:booktok/services/audio.dart';
import 'package:booktok/services/backup.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/services/path_guard.dart';
import 'package:booktok/services/podcasts.dart';
import 'package:booktok/services/stat_widgets.dart';
import 'package:booktok/services/storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory storageDir;
  late Directory outsideDir;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final ch in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers/events/booktok-audiobooks',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(ch), (call) async => 1);
    }
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
    Settings.i.reset(Settings.i.exportJson().keys.toList());

    storageDir = Directory.systemTemp.createTempSync('booktok_storage_test');
    outsideDir = Directory.systemTemp.createTempSync('booktok_outside_test');

    Storage.root = storageDir;
    Storage.books = Directory(p.join(storageDir.path, 'books'))..createSync(recursive: true);
    Storage.covers = Directory(p.join(storageDir.path, 'covers'))..createSync(recursive: true);
    Storage.cache = Directory(p.join(storageDir.path, 'cache'))..createSync(recursive: true);
    Storage.images = Directory(p.join(storageDir.path, 'images'))..createSync(recursive: true);
    Storage.data = Directory(p.join(storageDir.path, 'data'))..createSync(recursive: true);

    Library.i.books.clear();
    Library.i.folders.clear();
    Library.i.highlights.clear();
    Library.i.bookmarks.clear();
    Library.i.sessions.clear();
    Library.i.saved.clear();
    AudioLibrary.i.books.clear();
    Podcasts.i.subscriptions.clear();
    Podcasts.i.states.clear();
    Podcasts.i.showMarks.clear();
  });

  tearDown(() async {
    // Podcasts persists through a 500 ms debounce timer. Let any pending write land
    // before the storage directory is removed, so it cannot fail after teardown.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await Storage.savesDone();
    try {
      storageDir.deleteSync(recursive: true);
    } catch (_) {}
    try {
      outsideDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('PathGuard Unit Tests', () {
    test('PathGuard.isInside correctly identifies paths inside and outside storage root', () {
      final insideFile = File(p.join(Storage.books.path, 'valid.epub'));
      final outsideFile = File(p.join(outsideDir.path, 'danger.txt'));
      final etcHosts = Platform.isWindows ? 'C:\\Windows\\System32\\drivers\\etc\\hosts' : '/etc/hosts';

      expect(PathGuard.isInside(insideFile.path), isTrue);
      expect(PathGuard.isInside(outsideFile.path), isFalse);
      expect(PathGuard.isInside(etcHosts), isFalse);
      expect(PathGuard.isInside(''), isFalse);
      expect(PathGuard.isInside(null), isFalse);
      expect(PathGuard.isInside(storageDir.path), isFalse); // Root itself is not inside root
    });

    test('PathGuard.isSafeId rejects traversal sequences, slashes, and dots', () {
      expect(PathGuard.isSafeId('valid-id_123'), isTrue);
      expect(PathGuard.isSafeId('book-uuid-abc'), isTrue);
      expect(PathGuard.isSafeId(null), isFalse);
      expect(PathGuard.isSafeId(''), isFalse);
      expect(PathGuard.isSafeId('   '), isFalse);
      expect(PathGuard.isSafeId('.'), isFalse);
      expect(PathGuard.isSafeId('..'), isFalse);
      expect(PathGuard.isSafeId('../data'), isFalse);
      expect(PathGuard.isSafeId('..\\data'), isFalse);
      expect(PathGuard.isSafeId('a/b'), isFalse);
      expect(PathGuard.isSafeId('a\\b'), isFalse);
      expect(PathGuard.isSafeId('foo..bar'), isFalse);
      expect(PathGuard.isSafeId('sub/dir'), isFalse);
    });
  });

  group('Backup Restore Hardening', () {
    test('A backup entry with path /etc/hosts, or a temp file outside root, is not added and counts as missing', () async {
      // 1. Outside temp file that exists on disk
      final outsideFile = File(p.join(outsideDir.path, 'external_book.epub'))..writeAsStringSync('dummy');
      // 2. /etc/hosts path
      final etcHostsPath = Platform.isWindows ? 'C:\\Windows\\System32\\drivers\\etc\\hosts' : '/etc/hosts';

      final backupPayload = {
        'app': 'booktok',
        'version': Backup.version,
        'books': [
          {
            'id': 'book_outside_temp',
            'title': 'Outside Temp Book',
            'format': 'epub',
            'path': outsideFile.path,
          },
          {
            'id': 'book_etc_hosts',
            'title': 'System Hosts Book',
            'format': 'epub',
            'path': etcHostsPath,
          },
        ],
        'audiobooks': [
          {
            'id': 'audio_outside',
            'title': 'Outside Audio',
            'tracks': [
              {'title': 'Track 1', 'path': outsideFile.path, 'downloaded': true}
            ],
          }
        ],
        'podcasts': {
          'subscriptions': [],
          'states': {
            'ep_outside': {
              'episode': {
                'guid': 'ep_outside',
                'feedUrl': 'https://feed.example.com',
                'title': 'Episode',
                'audioUrl': 'https://feed.example.com/audio.mp3',
              },
              'localPath': outsideFile.path,
              'posMs': 1000,
              'updatedAt': DateTime.now().toIso8601String(),
            }
          }
        }
      };

      final result = await Backup.restore(backupPayload);

      // Books outside root are not added and count as missingBooks
      expect(result.missingBooks, equals(2));
      expect(Library.i.books, isEmpty);

      // Audiobook with outside track not added and counts as missingAudiobooks
      expect(result.missingAudiobooks, equals(1));
      expect(AudioLibrary.i.books, isEmpty);

      // Podcast state outside root has localPath sanitized to null
      expect(Podcasts.i.states['ep_outside']?.localPath, isNull);
    });

    test('A backup entry inside root is added (no regression)', () async {
      final insideBookFile = File(p.join(Storage.books.path, 'legit.epub'))..writeAsStringSync('legit content');
      final insideCoverFile = File(p.join(Storage.covers.path, 'legit.img'))..writeAsStringSync('cover');

      final backupPayload = {
        'app': 'booktok',
        'version': Backup.version,
        'books': [
          {
            'id': 'legit_1',
            'title': 'Legit Book',
            'format': 'epub',
            'path': insideBookFile.path,
            'coverPath': insideCoverFile.path,
          }
        ],
      };

      final result = await Backup.restore(backupPayload);

      expect(result.books, equals(1));
      expect(result.missingBooks, equals(0));
      expect(Library.i.books.length, equals(1));
      expect(Library.i.books.first.id, equals('legit_1'));
      expect(Library.i.books.first.path, equals(insideBookFile.path));
      expect(Library.i.books.first.coverPath, equals(insideCoverFile.path));
    });

    test('remove() on a book whose stored path is outside root does not delete the outside file', () async {
      final outsideFile = File(p.join(outsideDir.path, 'do_not_delete.txt'))..writeAsStringSync('precious data');
      expect(outsideFile.existsSync(), isTrue);

      final bookOutside = Book(
        id: 'external_book',
        title: 'External',
        format: BookFormat.epub,
        path: outsideFile.path,
      );
      Library.i.books.add(bookOutside);

      await Library.i.remove(bookOutside);

      // Verify the book was removed from library memory
      expect(Library.i.books.any((b) => b.id == 'external_book'), isFalse);
      // Verify the outside file was NOT deleted
      expect(outsideFile.existsSync(), isTrue, reason: 'PathGuard must prevent deletion of files outside storage root');
    });

    test('Folder with outside temp-file cover restores with null coverPath and deleteFolder does not delete outside file', () async {
      final outsideCoverFile = File(p.join(outsideDir.path, 'folder_outside_cover.png'))..writeAsStringSync('outside_folder_art');
      expect(outsideCoverFile.existsSync(), isTrue);

      final backupPayload = {
        'app': 'booktok',
        'version': Backup.version,
        'folders': [
          {
            'id': 'folder_vuln',
            'name': 'Vuln Folder',
            'color': 4284206591,
            'icon': 0,
            'coverPath': outsideCoverFile.path,
          }
        ],
      };

      await Backup.restore(backupPayload);

      final restoredFolder = Library.i.folders.firstWhere((f) => f.id == 'folder_vuln');
      expect(restoredFolder.coverPath, isNull, reason: 'Folder coverPath outside storage root must be sanitized to null');

      // Explicitly set an outside coverPath directly on folder and call deleteFolder
      final directFolder = Library.i.addFolder('Direct Outside Cover Folder');
      directFolder.coverPath = outsideCoverFile.path;
      Library.i.deleteFolder(directFolder);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(outsideCoverFile.existsSync(), isTrue, reason: 'deleteFolder must not delete outside file');

      // Test setFolderCover with an outside file as old cover: must not delete
      final testFolder = Library.i.addFolder('Test Cover Folder');
      testFolder.coverPath = outsideCoverFile.path;
      await Library.i.setFolderCover(testFolder, null);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(outsideCoverFile.existsSync(), isTrue, reason: 'setFolderCover clearing old cover must not delete outside file');
    });

    test('Audiobook remove() with outside cover does not delete outside file', () async {
      final outsideAudioCover = File(p.join(outsideDir.path, 'audio_outside_cover.png'))..writeAsStringSync('audio_art');
      expect(outsideAudioCover.existsSync(), isTrue);

      final audiobook = Audiobook(
        id: 'audio_test_vuln',
        title: 'Audio With Outside Cover',
        tracks: [AudioTrack(title: 'Track 1', path: 'https://stream.example.com/t1.mp3')],
        coverPath: outsideAudioCover.path,
      );
      AudioLibrary.i.books.add(audiobook);

      await AudioLibrary.i.remove(audiobook);
      expect(AudioLibrary.i.books.any((b) => b.id == 'audio_test_vuln'), isFalse);
      expect(outsideAudioCover.existsSync(), isTrue, reason: 'AudioLibrary.remove must not delete outside cover');

      // Also test removeTrackDownload and removeDownload with outside track paths
      final outsideTrackFile = File(p.join(outsideDir.path, 'outside_track.mp3'))..writeAsStringSync('audio_data');
      final dlAudiobook = Audiobook(
        id: 'audio_dl_test',
        title: 'DL Audio',
        tracks: [
          AudioTrack(title: 'Ch 1', path: outsideTrackFile.path, url: 'https://stream.example.com/ch1.mp3'),
        ],
      );
      AudioLibrary.i.books.add(dlAudiobook);

      await AudioLibrary.i.removeTrackDownload(dlAudiobook, 0);
      expect(outsideTrackFile.existsSync(), isTrue, reason: 'removeTrackDownload must not delete outside track file');

      dlAudiobook.tracks[0].path = outsideTrackFile.path;
      dlAudiobook.tracks[0].url = 'https://stream.example.com/ch1.mp3';
      await AudioLibrary.i.removeDownload(dlAudiobook);
      expect(outsideTrackFile.existsSync(), isTrue, reason: 'removeDownload must not delete outside track file');
    });

    test('Newer backup copy of existing audiobook with outside track is rejected without replacing or counting as missing, while new audiobook with outside track increments missingAudiobooks', () async {
      final existingAudiobook = Audiobook(
        id: 'audio_exist',
        title: 'Original Audio',
        addedAt: DateTime(2025, 1, 1),
        lastPlayedAt: DateTime(2025, 1, 1),
        tracks: [AudioTrack(title: 'Stream', path: 'https://remote.mp3')],
      );
      AudioLibrary.i.books.add(existingAudiobook);

      final outsideTrack = File(p.join(outsideDir.path, 'exploit_track.mp3'))..writeAsStringSync('exploit');
      final maliciousBackup = [
        {
          'id': 'audio_exist',
          'title': 'Newer Audio with Outside Local Track',
          'addedAt': DateTime(2025, 1, 1).toIso8601String(),
          'lastPlayedAt': DateTime(2025, 6, 1).toIso8601String(), // newer timestamp
          'tracks': [
            {
              'title': 'Local Exploit Track',
              'path': outsideTrack.path,
            }
          ]
        }
      ];

      final r = ImportResult();
      AudioLibrary.i.mergeBackup(maliciousBackup, r);

      // Existing book is unchanged and missingAudiobooks == 0
      expect(r.missingAudiobooks, equals(0));
      expect(AudioLibrary.i.books.single.title, equals('Original Audio'));
      expect(AudioLibrary.i.books.single.tracks.single.path, equals('https://remote.mp3'));

      // New audiobook with outside track increments missingAudiobooks
      final newAudioBackup = [
        {
          'id': 'audio_new_outside',
          'title': 'New Audio with Outside Local Track',
          'tracks': [
            {
              'title': 'Local Exploit Track',
              'path': outsideTrack.path,
            }
          ]
        }
      ];
      final rNew = ImportResult();
      AudioLibrary.i.mergeBackup(newAudioBackup, rNew);
      expect(rNew.missingAudiobooks, equals(1));
      expect(AudioLibrary.i.books.any((b) => b.id == 'audio_new_outside'), isFalse);
    });

    test('(a) restoring an audiobook with id ../data and https-only tracks is not added and increments missingAudiobooks', () async {
      final backup = {
        'app': 'booktok',
        'version': Backup.version,
        'audiobooks': [
          {
            'id': '../data',
            'title': 'Traversing Audio',
            'tracks': [
              {
                'title': 'Remote Track',
                'path': 'https://example.com/audio.mp3',
              }
            ]
          }
        ]
      };
      final res = await Backup.restore(backup);
      expect(res.missingAudiobooks, equals(1));
      expect(AudioLibrary.i.books.any((b) => b.id == '../data'), isFalse);
    });

    test('(b) restoring a book with id ../books is not added and increments missingBooks', () async {
      final validBookFile = File(p.join(Storage.books.path, 'valid_content.epub'))..writeAsStringSync('dummy epub');
      final backup = {
        'app': 'booktok',
        'version': Backup.version,
        'books': [
          {
            'id': '../books',
            'title': 'Traversing Book',
            'format': 'epub',
            'path': validBookFile.path,
          }
        ]
      };
      final res = await Backup.restore(backup);
      expect(res.missingBooks, equals(1));
      expect(Library.i.books.any((b) => b.id == '../books'), isFalse);
    });

    test('(c) defence in depth: an Audiobook with id ../data inserted directly into AudioLibrary, then remove(), leaves Storage.data in place', () async {
      final sentinel = File(p.join(Storage.data.path, 'data_sentinel.txt'))..writeAsStringSync('keep this alive');
      expect(Storage.data.existsSync(), isTrue);
      expect(sentinel.existsSync(), isTrue);

      final dangerousAudiobook = Audiobook(
        id: '../data',
        title: 'Dangerous Direct Audio',
        tracks: [AudioTrack(title: 'T1', path: 'https://example.com/t1.mp3')],
      );
      AudioLibrary.i.books.add(dangerousAudiobook);

      await AudioLibrary.i.remove(dangerousAudiobook);

      expect(Storage.data.existsSync(), isTrue);
      expect(sentinel.existsSync(), isTrue);
    });

    test('(d) defence in depth: a Book with id ../books inserted directly into Library, then remove(), leaves Storage.books and cache/../books.json sink in place', () async {
      final sentinel = File(p.join(Storage.books.path, 'books_sentinel.epub'))..writeAsStringSync('keep this alive');
      final rootBooksJsonSentinel = File(p.join(Storage.root.path, 'books.json'))..writeAsStringSync('keep this alive');
      expect(Storage.books.existsSync(), isTrue);
      expect(sentinel.existsSync(), isTrue);
      expect(rootBooksJsonSentinel.existsSync(), isTrue);

      final dangerousBook = Book(
        id: '../books',
        title: 'Dangerous Direct Book',
        format: BookFormat.epub,
        path: sentinel.path,
      );
      Library.i.books.add(dangerousBook);

      await Library.i.remove(dangerousBook);

      expect(Storage.books.existsSync(), isTrue);
      expect(rootBooksJsonSentinel.existsSync(), isTrue, reason: '<root>/books.json must survive remove() with traversing id');
    });

    test('(e) folders with unsafe traversal ids are ignored', () async {
      final backup = {
        'app': 'booktok',
        'version': Backup.version,
        'folders': [
          {
            'id': '../danger_folder',
            'name': 'Danger Folder',
          }
        ],
      };

      await Backup.restore(backup);

      expect(Library.i.folders.any((f) => f.id == '../danger_folder'), isFalse);
    });

    test('podcast listening sessions with URL bookId restore without being dropped', () async {
      final iso = DateTime.now().toIso8601String();
      final backup = {
        'app': 'booktok',
        'version': Backup.version,
        'sessions': [
          {
            'b': 'pod:https://example.com/feed.xml',
            's': iso,
            'd': 60,
            'm': 'podcast',
          }
        ]
      };

      await Backup.restore(backup);

      expect(
        Library.i.sessions.any((s) => s.bookId == 'pod:https://example.com/feed.xml'),
        isTrue,
        reason: 'Podcast sessions with feedUrl in bookId must not be dropped by PathGuard',
      );
    });
  });

  group('Restoring real backups', () {
    test('media files that are gone are handled, and their data is kept', () async {
      final b = Book(
        id: 'gone',
        title: 'gone',
        format: BookFormat.epub,
        path: File(p.join(storageDir.path, 'gone.epub')).path,
      );
      File(b.path).writeAsStringSync('content');
      Library.i.books.add(b);
      Library.i.highlights.add(Highlight(id: 'h', bookId: 'gone', block: 0, start: 0, end: 1, text: 'hi'));

      final saved = File(p.join(storageDir.path, 't.mp3'))..writeAsStringSync('x');
      AudioLibrary.i.books.addAll([
        Audiobook(id: 'files', title: 'Files', tracks: [AudioTrack(title: 't', path: '${storageDir.path}/never.mp3')]),
        Audiobook(id: 'dl', title: 'Downloaded', source: 'librivox', tracks: [AudioTrack(title: 't', path: saved.path, url: 'https://s/t.mp3')]),
      ]);

      final j = Map<String, dynamic>.from(jsonDecode(jsonEncode(Backup.export())));
      File(b.path).deleteSync();
      saved.deleteSync();
      Library.i.books.clear();
      Library.i.highlights.clear();
      AudioLibrary.i.books.clear();

      final r = await Backup.restore(j);
      expect(r.missingBooks, equals(1));
      expect(Library.i.books, isEmpty);
      expect(Library.i.highlights.single.bookId, equals('gone'));
      expect(r.missingAudiobooks, equals(1));
      expect(AudioLibrary.i.books.single.id, equals('dl'));
      expect(AudioLibrary.i.books.single.tracks.single.remote, isTrue);
    });

    test('restoring legacy literal json with radio and old settings succeeds', () async {
      final legacyBook = File(p.join(Storage.books.path, 'legacy.epub'))..writeAsStringSync('content');
      final escapedPath = jsonEncode(legacyBook.path);
      final rawJson = '''
{
  "app": "earlier-name",
  "version": 2,
  "books": [
    {
      "id": "legacy-book-1",
      "title": "Legacy Book",
      "format": "epub",
      "path": $escapedPath
    }
  ],
  "radio": {
    "country": "US",
    "stations": {
      "st-1": {
        "id": "st-1",
        "name": "Old Radio",
        "url": "https://stream.example.com/radio"
      }
    }
  },
  "settings": {
    "mono": true,
    "radius": 12.0
  }
}
''';
      final f = File(p.join(storageDir.path, 'legacy_literal.json'))..writeAsStringSync(rawJson);
      Library.i.books.clear();
      final readJson = await Backup.read(f.path);
      expect(readJson['app'], equals('earlier-name'));
      final r = await Backup.restore(readJson);
      expect(r.books, equals(1));
      expect(Library.i.books.single.id, equals('legacy-book-1'));
      expect(Library.i.byId('legacy-book-1')?.title, equals('Legacy Book'));
      expect(Settings.i.mono, isTrue);
      expect(Settings.i.radius, equals(12.0));
    });

    test('restoring booktok backup is accepted with [1, 1, 1, 1, 1] counts', () async {
      final bookFile = File(p.join(Storage.books.path, 'a.epub'))..writeAsStringSync('data');
      Library.i.books.add(Book(id: 'a', title: 'a', format: BookFormat.epub, path: bookFile.path));
      Library.i.highlights.add(Highlight(id: 'h', bookId: 'a', block: 0, start: 0, end: 1, text: 'hi'));
      AudioLibrary.i.books.add(Audiobook(id: 'x', title: 'X', tracks: [AudioTrack(title: 't', path: 'https://s/t.mp3')]));
      Podcasts.i.subscriptions.add(Podcast(feedUrl: 'https://f', title: 'Show'));
      Podcasts.i.states['g'] = EpisodeState(
        episode: Episode(guid: 'g', feedUrl: 'https://f', title: 'g', audioUrl: 'https://f/g.mp3'),
        posMs: 5000,
      );

      final j = Map<String, dynamic>.from(jsonDecode(jsonEncode(Backup.export())));
      final f = File(p.join(storageDir.path, 'booktok_backup.json'))..writeAsStringSync(jsonEncode(j));

      Library.i.books.clear();
      Library.i.highlights.clear();
      AudioLibrary.i.books.clear();
      Podcasts.i.subscriptions.clear();
      Podcasts.i.states.clear();

      final readJson = await Backup.read(f.path);
      expect(readJson['app'], equals('booktok'));
      final r = await Backup.restore(readJson);
      expect([r.books, r.audiobooks, r.shows, r.episodes, r.notes], equals([1, 1, 1, 1, 1]));
      expect(Library.i.books.single.id, equals('a'));
      expect(AudioLibrary.i.books.single.id, equals('x'));
      expect(Podcasts.i.subscriptions.single.title, equals('Show'));
      expect(Podcasts.i.states['g']!.posMs, equals(5000));
    });
  });

  group('Settings Import Hardening', () {
    test('Settings import ignores unknown keys and wrong-typed known keys, and accepts valid ones', () async {
      final initialDotGrid = Settings.i.dotGrid;

      final maliciousPayload = <String, dynamic>{
        'dotGrid': !initialDotGrid, // valid bool
        'fontFamily': 'Inter', // valid string
        'fontSize': 22, // valid int widened to double
        'unknownMaliciousKey': 'exploit_value', // unknown key -> must be ignored
        'mono': 'not_a_bool', // wrong type (String instead of bool) -> must be ignored
        'themeMode': 'dark_mode_string', // wrong type (String instead of int) -> must be ignored
        'accent': [1, 2, 3], // wrong type (List instead of int) -> must be ignored
        'dailyGoalMinutes': 45, // valid int
      };

      final ignoredCount = Settings.i.importJson(maliciousPayload);

      // Expect exactly 4 ignored keys: unknownMaliciousKey, mono, themeMode, accent
      expect(ignoredCount, equals(4));

      // Valid ones accepted:
      expect(Settings.i.dotGrid, equals(!initialDotGrid));
      expect(Settings.i.fontFamily, equals('Inter'));
      expect(Settings.i.fontSize, equals(22.0));
      expect(Settings.i.dailyGoalMinutes, equals(45));

      // Unknown key must NOT exist in export or internal settings
      final exported = Settings.i.exportJson();
      expect(exported.containsKey('unknownMaliciousKey'), isFalse);

      // Wrong-typed known keys retained their original/default state
      expect(Settings.i.mono, equals(false));
      expect(Settings.i.themeMode.index, equals(0));
    });

    test('widget.<kind> configuration maps round-trip through export/import with valid fields', () async {
      final styleToExport = WidgetStyle(
        font: 'Literata',
        opacity: 0.8,
        radius: 16.0,
        accent: const Color(0xFF2D6BFF),
        showGoal: false,
      );
      Settings.i.setWidgetStyle('recents', styleToExport.toJson());

      final exported = Settings.i.exportJson();
      expect(exported['widget.recents'], isA<Map>());

      // Clear the keys and assert widgetStyle('recents') is empty before importing
      Settings.i.reset(['widget.recents']);
      expect(Settings.i.widgetStyle('recents'), isEmpty);

      // Import exported JSON
      final ignored = Settings.i.importJson(exported);
      expect(ignored, equals(0));

      // Check stored values; presentation mapping is covered by widget_summary_parity_test.
      final restoredStyle = WidgetStyle.fromJson(Settings.i.widgetStyle('recents'));
      expect(restoredStyle.font, equals('Literata'));
      expect(restoredStyle.opacity, equals(0.8));
      expect(restoredStyle.radius, equals(16.0));
      expect(restoredStyle.accent, equals(const Color(0xFF2D6BFF)));
      expect(restoredStyle.showGoal, isFalse);
    });

    test('invalid fields in widget.* maps are dropped without crashing WidgetStyle.of', () async {
      Settings.i.reset(['widget.all']);
      final payload = <String, dynamic>{
        'widget.all': {
          'font': 5, // invalid type (int instead of String) -> dropped
          'opacity': 'x', // invalid type (String instead of num) -> dropped
          'accent': 123, // valid int -> accepted
        }
      };

      final ignored = Settings.i.importJson(payload);
      expect(ignored, equals(2)); // font and opacity dropped and counted

      // WidgetStyle.of('all') must not throw
      final style = WidgetStyle.fromJson(Settings.i.widgetStyle('all'));
      expect(style.accent?.toARGB32(), equals(123));
      expect(style.font, equals('Inter')); // falls back to default 'Inter'
      expect(style.opacity, equals(1.0)); // falls back to default 1.0
    });

    test('pendingDownloads with non-strings is rejected, and out-of-range enum indices are rejected', () async {
      // 1. List with non-String elements must be rejected
      final badDownloadsPayload = <String, dynamic>{
        'pendingDownloads': [1, 2, 3], // invalid elements
        'fypTopics': [123], // invalid elements
      };
      final ignoredList = Settings.i.importJson(badDownloadsPayload);
      expect(ignoredList, equals(2));
      expect(Settings.i.pendingDownloads, isEmpty);
      expect(Settings.i.fypTopics, isEmpty);

      // Valid string lists must be accepted
      final goodDownloadsPayload = <String, dynamic>{
        'pendingDownloads': ['book:1', 'ep:2'],
        'fypTopics': ['Science', 'History'],
      };
      final acceptedList = Settings.i.importJson(goodDownloadsPayload);
      expect(acceptedList, equals(0));
      expect(Settings.i.pendingDownloads, equals(['book:1', 'ep:2']));
      expect(Settings.i.fypTopics, equals(['Science', 'History']));

      // 2. Out-of-range enum indices must be rejected as mismatched
      final outOfRangeEnums = <String, dynamic>{
        'themeMode': 99, // out of range 0..2
        'brightnessEdge': 10, // out of range 0..3
        'fontSizeEdge': -1, // out of range 0..3
      };
      final ignoredEnums = Settings.i.importJson(outOfRangeEnums);
      expect(ignoredEnums, equals(3));
      expect(Settings.i.themeMode.index, equals(0)); // unchanged default
      expect(Settings.i.brightnessEdge.index, equals(0)); // unchanged default
      expect(Settings.i.fontSizeEdge.index, equals(3)); // unchanged default

      // Valid enum indices must be accepted
      final validEnums = <String, dynamic>{
        'themeMode': 1, // ThemeMode.light
        'brightnessEdge': 2, // EdgeSide.both
        'fontSizeEdge': 1, // EdgeSide.right
      };
      final acceptedEnums = Settings.i.importJson(validEnums);
      expect(acceptedEnums, equals(0));
      expect(Settings.i.themeMode.index, equals(1));
      expect(Settings.i.brightnessEdge.index, equals(2));
      expect(Settings.i.fontSizeEdge.index, equals(1));
    });
  });
}
