import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'storage.dart';

/// Security guard protecting against path traversal and unauthorized file system access.
///
/// Symlinks are not resolved: a link inside root that points outside is treated as inside. Accepted limit: root is app-private storage.
class PathGuard {
  PathGuard._();

  /// Validates that an entity ID is safe to use in file paths without path traversal.
  ///
  /// Safe IDs must be non-null, non-empty, equal to their basename, not '.',
  /// and contain no path separators ('/', '\') or directory traversal sequences ('..').
  static bool isSafeId(String? id) {
    if (id == null || id.isEmpty) return false;
    final trimmed = id.trim();
    if (trimmed.isEmpty || trimmed == '.' || trimmed == '..') return false;
    if (trimmed.contains('/') || trimmed.contains(r'\') || trimmed.contains('..')) return false;
    if (p.basename(trimmed) != trimmed) return false;
    return true;
  }

  /// Returns true only if [path] is safely located inside the app's storage root
  /// or one of its authorized storage directories (books, covers, cache, images, data).
  static bool isInside(String? path) {
    if (path == null) return false;
    final trimmed = path.trim();
    if (trimmed.isEmpty) return false;

    try {
      final normalized = p.normalize(p.absolute(trimmed));

      // Storage.root check
      try {
        final rootPath = Storage.root.path;
        if (p.isWithin(rootPath, normalized)) return true;
      } catch (_) {}

      // Defense-in-depth: check cache and images if configured outside root
      try {
        if (p.isWithin(Storage.cache.path, normalized)) return true;
      } catch (_) {}
      try {
        if (p.isWithin(Storage.images.path, normalized)) return true;
      } catch (_) {}
      try {
        if (p.isWithin(Storage.covers.path, normalized)) return true;
      } catch (_) {}
      try {
        if (p.isWithin(Storage.books.path, normalized)) return true;
      } catch (_) {}

      return false;
    } catch (_) {
      return false;
    }
  }

  /// Safely deletes a file only if it is within the storage root.
  /// If the check fails: skip the delete and debugPrint once. Never throws.
  static Future<bool> safeDeleteFile(File file) async {
    if (!isInside(file.path)) {
      debugPrint('PathGuard: skipped delete of file outside storage root: ${file.path}');
      return false;
    }
    if (await file.exists()) {
      try {
        await file.delete();
        return true;
      } catch (e) {
        debugPrint('PathGuard: error deleting file: $e');
        return false;
      }
    }
    return false;
  }

  /// Safely deletes a directory only if it is within the storage root.
  /// If the check fails: skip the delete and debugPrint once. Never throws.
  static Future<bool> safeDeleteDirectory(Directory dir, {bool recursive = false}) async {
    if (!isInside(dir.path)) {
      debugPrint('PathGuard: skipped delete of directory outside storage root: ${dir.path}');
      return false;
    }
    if (await dir.exists()) {
      try {
        await dir.delete(recursive: recursive);
        return true;
      } catch (e) {
        debugPrint('PathGuard: error deleting directory: $e');
        return false;
      }
    }
    return false;
  }
}
