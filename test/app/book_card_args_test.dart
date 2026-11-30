import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/route_args.dart';

void main() {
  const bookId = '11111111-1111-4111-8111-111111111111';

  group('BookCardArgs', () {
    test('needs only a book id', () {
      final args = BookCardArgs(bookId: bookId);

      expect(args.bookId, bookId);
      expect(args.reasonText, isNull);
      expect(args.reasonIsPersonalized, isFalse);
    });

    test('carries a personalized reason', () {
      final args = BookCardArgs(
        bookId: bookId,
        reasonText: '지친 하루 끝에 읽기 좋아요.',
        reasonIsPersonalized: true,
      );

      expect(args.reasonText, '지친 하루 끝에 읽기 좋아요.');
      expect(args.reasonIsPersonalized, isTrue);
    });

    test('allows a generic reason that is not personalized', () {
      final args = BookCardArgs(bookId: bookId, reasonText: '기본 이유');

      expect(args.reasonIsPersonalized, isFalse);
    });

    test('rejects a blank book id', () {
      expect(() => BookCardArgs(bookId: ''), throwsArgumentError);
      expect(() => BookCardArgs(bookId: '  '), throwsArgumentError);
    });

    test('rejects a blank reason text', () {
      expect(
        () => BookCardArgs(bookId: bookId, reasonText: ' '),
        throwsArgumentError,
      );
    });

    test('rejects personalized without a reason text', () {
      expect(
        () => BookCardArgs(bookId: bookId, reasonIsPersonalized: true),
        throwsArgumentError,
      );
    });

    test('is a value object', () {
      final a = BookCardArgs(bookId: bookId, reasonText: 'r');
      final b = BookCardArgs(bookId: bookId, reasonText: 'r');
      final other = BookCardArgs(bookId: bookId);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(other));
    });
  });
}
