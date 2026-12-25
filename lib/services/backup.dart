import 'dart:convert';
import 'dart:io';

import '../core/search_box.dart';
import '../core/settings.dart';
import 'audio.dart';
import 'library.dart';
import 'podcasts.dart';
import 'storage.dart';
import 'usage_log.dart';

/// What a restore did.
class ImportResult {
  ImportResult({this.books = 0, this.missingBooks = 0, this.audiobooks = 0, this.missingAudiobooks = 0, this.shows = 0, this.episodes = 0, this.notes = 0});
  int books;

  /// Books listed in the backup whose file isn't on this device.
  int missingBooks;
  int audiobooks;
  int missingAudiobooks;
  int shows;
  int episodes;

  /// Highlights and bookmarks added.
  int notes;
}

/// The whole app as one JSON file: everything except the media files and API keys.
class Backup {
  Backup._();

  static const version = 2;

  static Map<String, dynamic> export() => {
        'app': 'booktok',
        'version': version,
        'exportedAt': DateTime.now().toIso8601String(),
        ...Library.i.exportJson(),
        'audiobooks': AudioLibrary.i.books.map((b) => b.toJson()).toList(),
        'podcasts': Podcasts.i.toJson(),
        'searchHistory': SearchHistory.i.toJson(),
        'settings': Settings.i.exportJson(),
        'usage': UsageLog.i.rows.map((r) => r.toJson()).toList(),
      };

  /// Reads and checks a backup file; throws a readable message if it isn't one.
  static Future<Map<String, dynamic>> read(String path) async {
    final dynamic j;
    try {
      j = jsonDecode(await File(path).readAsString());
    } catch (_) {
      throw 'That file is not valid JSON.';
    }
    if (!_looksLikeBackup(j)) throw 'That file is not a BookTok backup.';
    return Map<String, dynamic>.from(j);
  }

  /// Checks the shape every export has had, not the app name in it: backups made
  /// under an earlier app name must still restore.
  static bool _looksLikeBackup(dynamic j) {
    if (j is! Map || j['app'] is! String || j['version'] is! int || j['settings'] is! Map) return false;
    final books = j['books'];
    return books is List && books.every((b) => b is Map && b['id'] is String && b['title'] is String && b['path'] is String);
  }

  /// Merges a backup in. Nothing is deleted: new items are added, and where an
  /// item exists on both sides the most recently used copy wins.
  static Future<ImportResult> restore(Map<String, dynamic> backup) async {
    // A backup from before the library folder was renamed has the old paths in it.
    final j = Map<String, dynamic>.from(Storage.mapStrings(backup, Storage.currentPath));
    final r = ImportResult();
    Library.i.mergeBackup(j, r);
    AudioLibrary.i.mergeBackup(j['audiobooks'], r);
    Podcasts.i.mergeBackup(j['podcasts'], r);
    // Legacy 'radio' key in backup JSON is ignored to preserve backwards compatibility with older backups.
    SearchHistory.i.mergeBackup(j['searchHistory']);
    UsageLog.i.mergeBackup(j['usage']);
    if (j['settings'] is Map) Settings.i.importJson(Map<String, dynamic>.from(j['settings']));
    return r;
  }
}
