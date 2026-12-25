import 'dart:convert';
import 'dart:io';

import 'package:booktok/core/settings.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/services/audio.dart';
import 'package:booktok/services/backup.dart';
import 'package:booktok/services/library.dart';
import 'package:booktok/services/podcasts.dart';
import 'package:booktok/services/storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory docs;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    docs = Directory.systemTemp.createTempSync('storage_migration');
  });

  tearDown(() {
    try {
      docs.deleteSync(recursive: true);
    } catch (_) {}
  });

  String at(String root, [String a = '', String b = '', String c = '']) => p.join(docs.path, root, a, b, c);

  void write(String path, Object json) => File(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(json is String ? json : jsonEncode(json));

  dynamic read(String path) => jsonDecode(File(path).readAsStringSync());

  void folders(String root) {
    for (final d in ['books', 'covers', 'cache', 'images', 'data']) {
      Directory(at(root, d)).createSync(recursive: true);
    }
  }

  /// A library as an earlier version left it: media files, and absolute paths to them in the JSON.
  void library(String root, {String title = 'One'}) {
    folders(root);
    write(at(root, 'books', 'b1.epub'), 'book');
    write(at(root, 'covers', 'b1.img'), 'cover');
    write(at(root, 'images', 'b1', '0.png'), 'image');
    write(at(root, 'audio', 'a1', '0.mp3'), 'audio');
    write(at(root, 'podcasts', 'e1.mp3'), 'episode');
    write(at(root, 'data', 'books.json'), [
      {'id': 'b1', 'title': title, 'format': 'epub', 'path': at(root, 'books', 'b1.epub'), 'coverPath': at(root, 'covers', 'b1.img')},
    ]);
    write(at(root, 'data', 'audiobooks.json'), [
      {
        'id': 'a1',
        'title': 'Audio',
        'tracks': [
          {'title': 't', 'path': at(root, 'audio', 'a1', '0.mp3'), 'ms': 5},
          {'title': 's', 'path': 'https://example.com/s.mp3', 'ms': 5},
        ],
      },
    ]);
    write(at(root, 'data', 'podcasts.json'), {
      'states': {
        'e1': {'localPath': at(root, 'podcasts', 'e1.mp3'), 'posMs': 9},
      },
    });
    write(at(root, 'cache', 'b1.json'), {
      'v': 2,
      'blocks': [
        {'t': 3, 'i': at(root, 'images', 'b1', '0.png')},
      ],
    });
  }

  void expectMoved() {
    final book = (read(at('booktok', 'data', 'books.json')) as List).single;
    expect(book['path'], at('booktok', 'books', 'b1.epub'));
    expect(book['coverPath'], at('booktok', 'covers', 'b1.img'));
    final tracks = (read(at('booktok', 'data', 'audiobooks.json')) as List).single['tracks'];
    expect(tracks[0]['path'], at('booktok', 'audio', 'a1', '0.mp3'));
    expect(tracks[1]['path'], 'https://example.com/s.mp3');
    final state = read(at('booktok', 'data', 'podcasts.json'))['states']['e1'];
    expect(state, {'localPath': at('booktok', 'podcasts', 'e1.mp3'), 'posMs': 9});
    final image = read(at('booktok', 'cache', 'b1.json'))['blocks'][0]['i'];
    expect(image, at('booktok', 'images', 'b1', '0.png'));
    for (final String path in [book['path'], book['coverPath'], tracks[0]['path'], state['localPath'], image]) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    expect(File(at('booktok', 'data', 'moved_from.json')).existsSync(), isFalse);
  }

  group('opening storage', () {
    test('a new install gets an empty library', () async {
      await Storage.open(docs);
      expect(Storage.root.path, at('booktok').replaceAll(RegExp(r'[\\/]+$'), ''));
      expect(Storage.data.existsSync(), isTrue);
      expect(Storage.data.listSync(), isEmpty);
    });

    test('an earlier library is moved, and its saved paths still open', () async {
      library('old_library');
      await Storage.open(docs);
      expect(Directory(at('old_library')).existsSync(), isFalse);
      expectMoved();

      // The next start changes nothing.
      await Storage.open(docs);
      expectMoved();
    });

    test('an existing library is never replaced, and the other folder is left alone', () async {
      library('booktok', title: 'Current');
      library('old_library', title: 'Earlier');
      await Storage.open(docs);
      expect((read(at('booktok', 'data', 'books.json')) as List).single['title'], 'Current');
      expect((read(at('old_library', 'data', 'books.json')) as List).single['title'], 'Earlier');
      expect(File(at('old_library', 'books', 'b1.epub')).existsSync(), isTrue);
    });

    test('folders that are not this app\'s library are left alone', () async {
      write(at('photos', 'data', 'books.json'), []); // an index, but not the folders
      folders('empty_layout'); // the folders, but no index
      write(at('empty_layout', 'data', 'unrelated.json'), {});
      write(p.join(docs.path, 'notes.txt'), 'a file');
      await Storage.open(docs);
      expect(Directory(at('photos')).existsSync(), isTrue);
      expect(Directory(at('empty_layout')).existsSync(), isTrue);
      expect(Storage.data.listSync(), isEmpty);
    });

    test('of several earlier libraries, the one used last is moved', () async {
      library('older', title: 'Older');
      library('newer', title: 'Newer');
      for (final f in Directory(at('older', 'data')).listSync().whereType<File>()) {
        f.setLastModifiedSync(DateTime(2020));
      }
      await Storage.open(docs);
      expect((read(at('booktok', 'data', 'books.json')) as List).single['title'], 'Newer');
      expect((read(at('older', 'data', 'books.json')) as List).single['title'], 'Older');
    });

    test('if the move cannot start, the earlier folder stays in use untouched', () async {
      library('old_library');
      // Something in the way of the marker, so the move fails before the rename.
      final block = Directory(at('old_library', 'data', 'moved_from.json'))..createSync();
      final before = File(at('old_library', 'data', 'books.json')).readAsStringSync();
      await Storage.open(docs);
      expect(p.basename(Storage.root.path), 'old_library');
      expect(File(at('old_library', 'data', 'books.json')).readAsStringSync(), before);
      expect(Directory(at('booktok')).existsSync(), isFalse);

      // It is tried again on the next start.
      block.deleteSync();
      await Storage.open(docs);
      expectMoved();
    });

    test('a move cut short before the paths were updated is finished', () async {
      library('old_library');
      write(at('old_library', 'data', 'moved_from.json'), {'path': p.join(docs.path, 'old_library')});
      Directory(at('old_library')).renameSync(p.join(docs.path, 'booktok'));
      await Storage.open(docs);
      expectMoved();
    });

    test('an unreadable index does not stop the rest', () async {
      library('old_library');
      write(at('old_library', 'data', 'usage.json'), '{"cut sh');
      await Storage.open(docs);
      expectMoved();
      expect(File(at('booktok', 'data', 'usage.json')).readAsStringSync(), '{"cut sh');
    });
  });

  group('backups', () {
    setUp(() async {
      for (final ch in ['xyz.luan/audioplayers', 'xyz.luan/audioplayers.global', 'xyz.luan/audioplayers.global/events', 'xyz.luan/audioplayers/events/booktok-audiobooks']) {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(ch), (_) async => null);
      }
      SharedPreferences.setMockInitialValues({});
      await Settings.i.load();
      Library.i.books.clear();
      AudioLibrary.i.books.clear();
      Podcasts.i.states.clear();
    });

    test('one made before the move finds the files in the new folder', () async {
      library('old_library');
      final backup = {
        'app': 'earlier-name',
        'version': 2,
        'books': read(at('old_library', 'data', 'books.json')),
        'audiobooks': read(at('old_library', 'data', 'audiobooks.json')),
        'settings': <String, dynamic>{},
      };
      await Storage.open(docs);
      final file = File(p.join(docs.path, 'backup.json'))..writeAsStringSync(jsonEncode(backup));

      final r = await Backup.restore(await Backup.read(file.path));
      expect([r.books, r.missingBooks, r.audiobooks, r.missingAudiobooks], [1, 0, 1, 0]);
      final Book b = Library.i.books.single;
      expect(b.path, at('booktok', 'books', 'b1.epub'));
      expect(b.coverPath, at('booktok', 'covers', 'b1.img'));
      expect(AudioLibrary.i.books.single.tracks.first.path, at('booktok', 'audio', 'a1', '0.mp3'));
      // Let the debounced saves land before the folder is removed.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      await Storage.savesDone();
    });

    test('paths that did not come from a library folder are not changed', () async {
      await Storage.open(docs);
      write(at('booktok', 'books', 'b1.epub'), 'book');
      for (final path in [
        'https://example.com/books/b1.epub',
        'books/b1.epub',
        p.join(docs.parent.path, 'elsewhere', 'books', 'b1.epub'),
        at('old_library', 'books', 'missing.epub'),
        at('old_library', 'data', 'books.json'),
        at('booktok', 'books', 'b1.epub'),
      ]) {
        expect(Storage.currentPath(path), path);
      }
      expect(Storage.currentPath(at('old_library', 'books', 'b1.epub')), at('booktok', 'books', 'b1.epub'));
    });

    test('JSON with a different structure is refused', () async {
      final ok = {'app': 'any', 'version': 2, 'books': <Object>[], 'settings': <String, Object>{}};
      final file = File(p.join(docs.path, 'backup.json'));
      Future<Map<String, dynamic>> readBack(Object json) {
        file.writeAsStringSync(jsonEncode(json));
        return Backup.read(file.path);
      }

      expect(await readBack(ok), ok);
      for (final bad in [
        [ok],
        {...ok}..remove('app'),
        {...ok, 'version': '2'},
        {...ok, 'books': <String, Object>{}},
        {...ok, 'books': ['b1']},
        {...ok, 'books': [{'title': 'no id'}]},
        {...ok}..remove('settings'),
      ]) {
        await expectLater(readBack(bad), throwsA(contains('not a BookTok backup')), reason: jsonEncode(bad));
      }
    });
  });
}
