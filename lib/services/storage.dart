import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// App folders and small JSON persistence helpers.
class Storage {
  Storage._();

  static late Directory root;
  static late Directory books;
  static late Directory covers;
  static late Directory cache;
  static late Directory images;
  static late Directory data;

  static const _folder = 'booktok';

  /// Folders made on every start, so a library from any version has all of them.
  static const _always = ['books', 'covers', 'cache', 'images', 'data'];

  /// The index files kept in `data`. A folder needs at least one to count as a library.
  static const _indexes = [
    'books', 'folders', 'highlights', 'bookmarks', 'sessions', 'saved', //
    'audiobooks', 'podcasts', 'usage', 'search_history',
  ];

  /// Folders under the root that saved paths can point into.
  static const _media = ['books', 'covers', 'cache', 'images', 'audio', 'podcasts'];

  /// Written before a move and removed once every saved path is updated, so a
  /// move that is cut short is finished on the next start.
  static const _marker = 'moved_from';

  static Future<void> init() async => open(await getApplicationDocumentsDirectory());

  /// Sets up the storage folders inside [docs].
  @visibleForTesting
  static Future<void> open(Directory docs) async {
    root = await _adoptEarlierRoot(docs, Directory(p.join(docs.path, _folder)));
    books = Directory(p.join(root.path, 'books'));
    covers = Directory(p.join(root.path, 'covers'));
    cache = Directory(p.join(root.path, 'cache'));
    images = Directory(p.join(root.path, 'images'));
    data = Directory(p.join(root.path, 'data'));
    for (final d in [root, books, covers, cache, images, data]) {
      await d.create(recursive: true);
    }
    await _updateMovedPaths();
  }

  /// Earlier versions kept the library in a folder with another name. If [target]
  /// does not exist yet, finds that folder by its contents and renames it.
  /// Nothing is copied, merged or deleted. If the rename fails, the earlier
  /// folder stays in use and the move is tried again on the next start.
  static Future<Directory> _adoptEarlierRoot(Directory docs, Directory target) async {
    if (await FileSystemEntity.type(target.path) != FileSystemEntityType.notFound) return target;
    final earlier = await _findEarlierRoot(docs);
    if (earlier == null) return target;
    try {
      final marker = File(p.join(earlier.path, 'data', '$_marker.json'));
      await marker.writeAsString(jsonEncode({'path': earlier.path}), flush: true);
      return await earlier.rename(target.path);
    } catch (e) {
      debugPrint('[storage] library folder not moved: $e');
      return earlier;
    }
  }

  /// The most recently used folder in [docs] that is laid out like this app's library.
  static Future<Directory?> _findEarlierRoot(Directory docs) async {
    Directory? best;
    DateTime? bestAt;
    try {
      await for (final d in docs.list(followLinks: false)) {
        if (d is! Directory) continue;
        final at = await _libraryUsedAt(d);
        if (at != null && (bestAt == null || at.isAfter(bestAt))) {
          best = d;
          bestAt = at;
        }
      }
    } on FileSystemException catch (e) {
      debugPrint('[storage] could not look for an earlier library: $e');
    }
    return best;
  }

  /// When the library in [dir] was last written, or null if it isn't one.
  static Future<DateTime?> _libraryUsedAt(Directory dir) async {
    try {
      for (final name in _always) {
        if (!await Directory(p.join(dir.path, name)).exists()) return null;
      }
      DateTime? last;
      for (final name in _indexes) {
        final f = File(p.join(dir.path, 'data', '$name.json'));
        if (!await f.exists()) continue;
        final at = await f.lastModified();
        if (last == null || at.isAfter(last)) last = at;
      }
      return last;
    } on FileSystemException {
      return null; // Not readable, so not ours.
    }
  }

  /// The indexes and the parsed-book cache hold absolute paths. After a move,
  /// points the ones inside the old folder at the new one.
  static Future<void> _updateMovedPaths() async {
    final marker = _file(_marker);
    if (!await marker.exists()) return;
    try {
      final from = (await readJson(_marker) as Map)['path'] as String;
      if (p.equals(from, root.path)) return; // The rename failed; nothing moved.
      for (final dir in [data, cache]) {
        await for (final f in dir.list(followLinks: false)) {
          if (f is File && p.extension(f.path) == '.json' && !p.equals(f.path, marker.path)) await _updatePathsIn(f, from);
        }
      }
      await marker.delete();
    } catch (e) {
      debugPrint('[storage] saved paths not all updated, trying again next start: $e');
    }
  }

  static Future<void> _updatePathsIn(File f, String from) async {
    final dynamic before;
    try {
      before = jsonDecode(await f.readAsString());
    } on FormatException {
      return; // Unreadable before the move too.
    }
    var changed = false;
    final after = mapStrings(before, (s) {
      if (!p.isAbsolute(s) || !p.isWithin(from, s)) return s;
      changed = true;
      return p.join(root.path, p.relative(s, from: from));
    });
    if (!changed) return;
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(after), flush: true);
    await tmp.rename(f.path);
  }

  /// [json] with every string value (not map keys) passed through [f].
  static dynamic mapStrings(dynamic json, String Function(String) f) {
    if (json is String) return f(json);
    if (json is List) return [for (final v in json) mapStrings(v, f)];
    if (json is Map) return json.map((name, v) => MapEntry(name, mapStrings(v, f)));
    return json;
  }

  /// Where the file at [path] is now, if [path] was saved while the library folder
  /// had another name and the file is in the current one. Otherwise [path] unchanged.
  static String currentPath(String path) {
    try {
      final docs = root.parent.path;
      if (!p.isAbsolute(path) || !p.isWithin(docs, path) || p.isWithin(root.path, path)) return path;
      final parts = p.split(p.relative(path, from: docs));
      if (parts.length < 3 || !_media.contains(parts[1])) return path;
      final now = p.joinAll([root.path, ...parts.skip(1)]);
      return File(now).existsSync() ? now : path;
    } catch (_) {
      return path;
    }
  }

  static File _file(String name) => File(p.join(data.path, '$name.json'));

  static Future<dynamic> readJson(String name) async {
    final f = _file(name);
    if (!await f.exists()) return null;
    try {
      return jsonDecode(await f.readAsString());
    } catch (_) {
      return null;
    }
  }

  /// The last save queued for each file.
  static final Map<String, Future<void>> _saves = {};

  /// Writes atomically (temp file + rename) so a crash never corrupts data.
  /// Saves of the same file run one after another, because they share a temp file.
  static Future<void> writeJson(String name, Object value) async {
    final f = _file(name);
    final json = jsonEncode(value);
    final before = _saves[f.path];
    final save = before == null ? _replace(f, json) : before.then((_) => _replace(f, json), onError: (_) => _replace(f, json));
    _saves[f.path] = save;
    try {
      await save;
    } finally {
      if (identical(_saves[f.path], save)) _saves.remove(f.path);
    }
  }

  static Future<void> _replace(File f, String json) async {
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(json, flush: true);
    await tmp.rename(f.path);
  }

  /// Completes when every save started so far has finished.
  @visibleForTesting
  static Future<void> savesDone() async {
    while (_saves.isNotEmpty) {
      await Future.wait([for (final s in _saves.values) s.catchError((_) {})]);
    }
  }
}
