import 'package:booktok/models/book.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Book notes serialization and backward compatibility', () {
    test('default notes is empty string', () {
      final b = Book(
        id: 'test-1',
        title: 'Title',
        format: BookFormat.epub,
        path: '/test/path.epub',
      );
      expect(b.notes, isEmpty);
    });

    test('notes serialize to json and deserialize accurately', () {
      final b = Book(
        id: 'test-2',
        title: 'With Notes',
        format: BookFormat.epub,
        path: '/test/path.epub',
        notes: 'Great thoughts on chapter 3.',
      );
      final json = b.toJson();
      expect(json['notes'], 'Great thoughts on chapter 3.');

      final roundTrip = Book.fromJson(json);
      expect(roundTrip.notes, 'Great thoughts on chapter 3.');
    });

    test('backward compatibility: legacy JSON without notes loads with empty default', () {
      final legacyJson = <String, dynamic>{
        'id': 'legacy-1',
        'title': 'Old Book',
        'format': 'epub',
        'path': '/legacy/path.epub',
      };
      final book = Book.fromJson(legacyJson);
      expect(book.notes, '');
    });
  });
}
