import 'metadata.dart';

String normalizeTitle(String title) =>
    title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

String normalizeAuthor(String author) {
  final first = author.split(',').first.split(' and ').first;
  return first.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}

List<BookInfo> mergeAndDedupeBooks(List<BookInfo> gutenbergBooks, List<BookInfo> openLibraryBooks) {
  final seen = <String>{};
  final result = <BookInfo>[];

  // Prioritize Gutenberg books because they have free download links
  for (final b in gutenbergBooks) {
    final key = '${normalizeTitle(b.title)}_${normalizeAuthor(b.author)}';
    if (seen.add(key)) {
      result.add(b);
    }
  }

  for (final b in openLibraryBooks) {
    final key = '${normalizeTitle(b.title)}_${normalizeAuthor(b.author)}';
    if (seen.add(key)) {
      result.add(b);
    }
  }

  return result;
}

class CatalogSearchService {
  static Future<List<BookInfo>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    List<BookInfo> gut = const [];
    List<BookInfo> ol = const [];

    await Future.wait([
      Metadata.gutenberg(q).then((res) => gut = res).catchError((_) => <BookInfo>[]),
      Metadata.openLibrary(q, limit: 30).then((res) => ol = res).catchError((_) => <BookInfo>[]),
    ]);

    return mergeAndDedupeBooks(gut, ol);
  }

  static Future<List<BookInfo>> freeClassics() async {
    try {
      return await Metadata.popular('classics');
    } catch (_) {
      return const [];
    }
  }

  static Future<List<BookInfo>> popular() async {
    try {
      return await Metadata.catalogPopular('popular');
    } catch (_) {
      return const [];
    }
  }

  static Future<List<BookInfo>> topic(String keyword) async {
    try {
      return await Metadata.popular(keyword);
    } catch (_) {
      return const [];
    }
  }
}
