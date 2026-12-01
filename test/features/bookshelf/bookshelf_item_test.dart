import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/bookshelf/domain/bookshelf_item.dart';

void main() {
  const bookId = '11111111-1111-4111-8111-111111111111';
  const userId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  final savedAt = DateTime.utc(2026, 11, 30, 9, 30);

  group('BookshelfItem', () {
    test('a guest item has no user id', () {
      final item = BookshelfItem(bookId: bookId, savedAt: savedAt);

      expect(item.userId, isNull);
      expect(item.isGuest, isTrue);
      expect(item.bookId, bookId);
      expect(item.savedAt, savedAt);
    });

    test('a signed-in item keeps its user id', () {
      final item = BookshelfItem(
        userId: userId,
        bookId: bookId,
        savedAt: savedAt,
      );

      expect(item.userId, userId);
      expect(item.isGuest, isFalse);
    });

    test('rejects a book id that is not a canonical UUID', () {
      expect(
        () => BookshelfItem(bookId: 'book-1', savedAt: savedAt),
        throwsArgumentError,
      );
      expect(
        () => BookshelfItem(
          bookId: '11111111-1111-4111-8111-11111111111A',
          savedAt: savedAt,
        ),
        throwsArgumentError,
      );
    });

    test('rejects a user id that is not a canonical UUID', () {
      expect(
        () => BookshelfItem(userId: 'user-1', bookId: bookId, savedAt: savedAt),
        throwsArgumentError,
      );
    });

    test('rejects a savedAt that is not UTC', () {
      expect(
        () => BookshelfItem(bookId: bookId, savedAt: DateTime(2026, 11, 30)),
        throwsArgumentError,
      );
    });

    test('is a value object', () {
      final a = BookshelfItem(bookId: bookId, savedAt: savedAt);
      final b = BookshelfItem(bookId: bookId, savedAt: savedAt);
      final other = BookshelfItem(
        userId: userId,
        bookId: bookId,
        savedAt: savedAt,
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(other));
    });
  });
}
