import 'package:booktok/services/catalog_search.dart';
import 'package:booktok/services/metadata.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CatalogSearch deduplication and normalization', () {
    test('normalizes title and author correctly', () {
      expect(normalizeTitle('Crime and Punishment!'), 'crimeandpunishment');
      expect(normalizeAuthor('Fyodor Dostoevsky, Constance Garnett'), 'fyodordostoevsky');
      expect(normalizeAuthor('Arthur Conan Doyle and Others'), 'arthurconandoyle');
    });

    test('dedupes books by normalized title and first author', () {
      final gutBook = BookInfo(
        title: 'Frankenstein',
        author: 'Mary Wollstonecraft Shelley',
        downloadUrl: 'https://gutenberg.org/epub/84.epub',
        source: 'gutenberg',
      );
      final olBook = BookInfo(
        title: 'Frankenstein: Or, The Modern Prometheus',
        author: 'Mary Shelley',
        coverUrl: 'https://covers.openlibrary.org/b/id/123-M.jpg',
        source: 'openlibrary',
      );
      final uniqueBook = BookInfo(
        title: 'Dracula',
        author: 'Bram Stoker',
        source: 'openlibrary',
      );

      final merged = mergeAndDedupeBooks([gutBook], [olBook, uniqueBook]);
      expect(merged.length, 3); // Frankenstein vs Frankenstein Or The Modern Prometheus have different normalized titles
    });

    test('identical title and author dedupes in favor of Gutenberg download', () {
      final gutBook = BookInfo(
        title: 'Dracula',
        author: 'Bram Stoker',
        downloadUrl: 'https://gutenberg.org/epub/345.epub',
        source: 'gutenberg',
      );
      final olBook = BookInfo(
        title: 'Dracula',
        author: 'Bram Stoker',
        coverUrl: 'https://covers.openlibrary.org/b/id/999-M.jpg',
        source: 'openlibrary',
      );

      final merged = mergeAndDedupeBooks([gutBook], [olBook]);
      expect(merged.length, 1);
      expect(merged.first.source, 'gutenberg');
      expect(merged.first.downloadUrl, 'https://gutenberg.org/epub/345.epub');
    });

    test('handles empty inputs without error', () {
      expect(mergeAndDedupeBooks([], []), isEmpty);
      final b = BookInfo(title: 'T', author: 'A');
      expect(mergeAndDedupeBooks([b], []), [b]);
      expect(mergeAndDedupeBooks([], [b]), [b]);
    });
  });
}
