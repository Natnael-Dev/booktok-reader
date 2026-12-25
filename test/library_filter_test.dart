import 'package:booktok/models/book.dart';
import 'package:booktok/widgets/library_filter_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LibraryFilterState', () {
    test('initial state is inactive with default values', () {
      final state = LibraryFilterState();
      expect(state.isActive, isFalse);
      expect(state.searchQuery, isEmpty);
      expect(state.status, 'all');
      expect(state.format, 'all');
      expect(state.favouritesOnly, isFalse);
    });

    test('search query activates filter', () {
      final state = LibraryFilterState(searchQuery: 'Dune');
      expect(state.isActive, isTrue);
    });

    test('status filter activates filter', () {
      final state = LibraryFilterState(status: 'reading');
      expect(state.isActive, isTrue);
    });

    test('format filter activates filter', () {
      final state = LibraryFilterState(format: 'epub');
      expect(state.isActive, isTrue);
    });

    test('favouritesOnly activates filter', () {
      final state = LibraryFilterState(favouritesOnly: true);
      expect(state.isActive, isTrue);
    });

    test('clear resets all fields to default inactive state', () {
      final state = LibraryFilterState(
        searchQuery: 'Asimov',
        status: 'finished',
        format: 'pdf',
        favouritesOnly: true,
      );
      expect(state.isActive, isTrue);

      state.clear();
      expect(state.isActive, isFalse);
      expect(state.searchQuery, isEmpty);
      expect(state.status, 'all');
      expect(state.format, 'all');
      expect(state.favouritesOnly, isFalse);
    });

    test('collection filter activates the filter and clears back to all', () {
      final state = LibraryFilterState(folderId: 'classics');
      expect(state.isActive, isTrue);
      expect(state.copy().folderId, 'classics');

      state.clear();
      expect(state.folderId, 'all');
      expect(state.isActive, isFalse);
    });

    test('copy creates an independent instance', () {
      final orig = LibraryFilterState(
        searchQuery: 'Neuromancer',
        status: 'reading',
        format: 'epub',
        favouritesOnly: true,
      );
      final clone = orig.copy();

      expect(clone.searchQuery, orig.searchQuery);
      expect(clone.status, orig.status);
      expect(clone.format, orig.format);
      expect(clone.favouritesOnly, orig.favouritesOnly);

      clone.searchQuery = 'Changed';
      expect(orig.searchQuery, 'Neuromancer');
    });
  });

  group('Library filtering logic combinations', () {
    final book1 = Book(
      id: '1',
      title: 'Foundation',
      author: 'Isaac Asimov',
      format: BookFormat.epub,
      path: '',
      status: ReadStatus.reading,
      progress: 0.35,
      favorite: true,
      folderIds: ['sci-fi'],
    );
    final book2 = Book(
      id: '2',
      title: 'The Hobbit',
      author: 'J.R.R. Tolkien',
      format: BookFormat.pdf,
      path: '',
      status: ReadStatus.finished,
      progress: 1.0,
      favorite: false,
      folderIds: ['fantasy'],
    );
    final book3 = Book(
      id: '3',
      title: 'Dune Messiah',
      author: 'Frank Herbert',
      format: BookFormat.docx,
      path: '',
      status: ReadStatus.unread,
      progress: 0.0,
      favorite: true,
      folderIds: ['sci-fi'],
    );

    final books = [book1, book2, book3];

    List<Book> applyFilter(List<Book> list, LibraryFilterState filter, {String chip = 'all'}) {
      return list.where((b) {
        if (chip != 'all' && chip != 'books') {
          if (!b.folderIds.contains(chip)) return false;
        }
        switch (filter.status) {
          case 'reading':
            if (b.status != ReadStatus.reading) return false;
          case 'unread':
            if (b.status != ReadStatus.unread) return false;
          case 'finished':
            if (b.status != ReadStatus.finished) return false;
          case 'all':
          default:
            break;
        }
        if (filter.format != 'all') {
          if (b.format.name.toLowerCase() != filter.format.toLowerCase()) return false;
        }
        if (filter.favouritesOnly && !b.favorite) return false;
        if (filter.searchQuery.isNotEmpty) {
          final q = filter.searchQuery.toLowerCase();
          final mTitle = b.title.toLowerCase().contains(q);
          final mAuthor = b.author.toLowerCase().contains(q);
          if (!mTitle && !mAuthor) return false;
        }
        return true;
      }).toList();
    }

    test('default filter returns all books', () {
      final res = applyFilter(books, LibraryFilterState());
      expect(res.length, 3);
    });

    test('filter by status reading', () {
      final res = applyFilter(books, LibraryFilterState(status: 'reading'));
      expect(res.map((b) => b.id).toList(), ['1']);
    });

    test('filter by status finished', () {
      final res = applyFilter(books, LibraryFilterState(status: 'finished'));
      expect(res.map((b) => b.id).toList(), ['2']);
    });

    test('filter by format pdf', () {
      final res = applyFilter(books, LibraryFilterState(format: 'pdf'));
      expect(res.map((b) => b.id).toList(), ['2']);
    });

    test('filter by favourites only', () {
      final res = applyFilter(books, LibraryFilterState(favouritesOnly: true));
      expect(res.map((b) => b.id).toList(), ['1', '3']);
    });

    test('filter by search query matching title', () {
      final res = applyFilter(books, LibraryFilterState(searchQuery: 'hobbit'));
      expect(res.map((b) => b.id).toList(), ['2']);
    });

    test('filter by search query matching author', () {
      final res = applyFilter(books, LibraryFilterState(searchQuery: 'Herbert'));
      expect(res.map((b) => b.id).toList(), ['3']);
    });

    test('combined status, format and favourites filter', () {
      final res = applyFilter(
        books,
        LibraryFilterState(
          status: 'reading',
          format: 'epub',
          favouritesOnly: true,
        ),
      );
      expect(res.map((b) => b.id).toList(), ['1']);
    });

    test('filter by collection chip', () {
      final res = applyFilter(books, LibraryFilterState(), chip: 'sci-fi');
      expect(res.map((b) => b.id).toList(), ['1', '3']);
    });
  });
}
