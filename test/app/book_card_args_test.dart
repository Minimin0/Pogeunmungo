import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/catalog_format_exception.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';

import '../support/catalog_json.dart';

void main() {
  const bookId = '11111111-1111-4111-8111-111111111111';

  group('BookCardArgs', () {
    test('needs only a book id', () {
      final args = BookCardArgs(bookId: bookId);

      expect(args.bookId, bookId);
      expect(args.catalogVersion, isNull);
      expect(args.reason, isNull);
      expect(args.reasonText, isNull);
      expect(args.reasonIsPersonalized, isFalse);
    });

    test('carries only a reason derived from the selected book', () {
      final book = Book.fromJson(validBookJson());
      final args = BookCardArgs.forRecommendation(
        book: book,
        currentCatalogVersion: book.catalogVersion,
        theme: EmotionTheme.tiredDay,
      ).valueOrNull!;

      expect(
        args.reasonText,
        book.reasonFor(theme: EmotionTheme.tiredDay).text,
      );
      expect(args.reason?.source, ReasonSource.theme);
      expect(args.reasonIsPersonalized, isTrue);
      expect(args.catalogVersion, book.catalogVersion);
    });

    test('allows a generic reason that is not personalized', () {
      final book = Book.fromJson(validBookJson());
      final args = BookCardArgs.forRecommendation(
        book: book,
        currentCatalogVersion: book.catalogVersion,
        theme: EmotionTheme.freshStart,
      ).valueOrNull!;

      expect(args.reason?.source, ReasonSource.fallback);
      expect(args.reasonText, book.recommendationReasons['default']);
      expect(args.reasonIsPersonalized, isFalse);
    });

    test('rejects a blank or malformed book id', () {
      expect(() => BookCardArgs(bookId: ''), throwsArgumentError);
      expect(() => BookCardArgs(bookId: '  '), throwsArgumentError);
      expect(() => BookCardArgs(bookId: 'not-a-uuid'), throwsArgumentError);
    });

    test('rejects a blank reason at the book trust boundary', () {
      expect(
        () => Book.fromJson(
          validBookJson()..['recommendationReasons'] = {'default': ' '},
        ),
        throwsA(isA<CatalogFormatException>()),
      );
    });

    test('never constructs personalized without a derived reason', () {
      final book = Book.fromJson(validBookJson());
      final args = BookCardArgs.forRecommendation(
        book: book,
        currentCatalogVersion: book.catalogVersion,
        restGoal: RestGoal.comfort,
      ).valueOrNull!;

      expect(args.reasonIsPersonalized, isTrue);
      expect(args.reasonText, isNotEmpty);
    });

    test('is a value object', () {
      final book = Book.fromJson(validBookJson());
      final a = BookCardArgs.forRecommendation(
        book: book,
        currentCatalogVersion: book.catalogVersion,
        theme: EmotionTheme.tiredDay,
      ).valueOrNull!;
      final b = BookCardArgs.forRecommendation(
        book: book,
        currentCatalogVersion: book.catalogVersion,
        theme: EmotionTheme.tiredDay,
      ).valueOrNull!;
      final other = BookCardArgs(bookId: bookId);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(other));
    });

    test('rejects stale and inactive recommendations', () {
      final book = Book.fromJson(validBookJson());
      final stale = BookCardArgs.forRecommendation(
        book: book,
        currentCatalogVersion: 'newer',
      );
      expect(stale.failureOrNull?.code, DomainErrorCode.catalogMismatch);

      final inactive = Book.fromJson(validBookJson()..['isActive'] = false);
      final unavailable = BookCardArgs.forRecommendation(
        book: inactive,
        currentCatalogVersion: inactive.catalogVersion,
      );
      expect(unavailable.failureOrNull?.code, DomainErrorCode.catalogMismatch);
    });

    test('detects a version change after the route argument was created', () {
      final book = Book.fromJson(validBookJson());
      final args = BookCardArgs.forRecommendation(
        book: book,
        currentCatalogVersion: book.catalogVersion,
      ).valueOrNull!;

      expect(args.isCurrentCatalogVersion(book.catalogVersion), isTrue);
      expect(args.isCurrentCatalogVersion('2026.12.01'), isFalse);
      expect(
        BookCardArgs(bookId: bookId).isCurrentCatalogVersion('any'),
        isTrue,
      );
    });
  });
}
