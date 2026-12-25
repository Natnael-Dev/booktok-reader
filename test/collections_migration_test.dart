import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:booktok/services/folders.dart';
import 'package:booktok/models/book.dart';

void main() {
  group('Collections legacy folder migration', () {
    test('Old folder JSON payload with a legacy radio entry still deserializes', () {
      // Folders saved by an old schema: an old colour and a radio-era kind/icon.
      const legacyFoldersJson = '''
      [
        {
          "id": "folder_books_1",
          "name": "Classics",
          "color": 4284206591,
          "icon": 0,
          "coverPath": null
        },
        {
          "id": "folder_radio_1",
          "name": "Jazz & News Radio",
          "color": 4294940672,
          "icon": 2,
          "coverPath": null
        }
      ]
      ''';

      final list = jsonDecode(legacyFoldersJson) as List;
      final folders = list.map((j) => Folder.fromJson(j as Map<String, dynamic>)).toList();

      expect(folders.length, 2);
      expect(folders[0].id, 'folder_books_1');
      expect(folders[0].name, 'Classics');
      expect(folders[0].color, 4284206591);
      expect(folders[1].id, 'folder_radio_1');
      expect(folders[1].name, 'Jazz & News Radio');
    });

    test('Collections still cover the three live kinds after radio removal', () {
      expect(FolderKind.values, [FolderKind.books, FolderKind.audio, FolderKind.podcasts]);
      expect(countOf(0, FolderKind.podcasts), '0 shows');
      expect(countOf(1, FolderKind.podcasts), '1 show');
      expect(countOf(5, FolderKind.audio), '5 audiobooks');
    });
  });
}
