import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/catalog_format_exception.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';

import '../../support/catalog_json.dart';

Matcher throwsCatalogFormat(String messagePart) => throwsA(
  isA<CatalogFormatException>().having(
    (e) => e.message,
    'message',
    contains(messagePart),
  ),
);

void main() {
  group('Book.fromJson', () {
    test('parses a valid book into typed fields', () {
      final book = Book.fromJson(validBookJson());

      expect(book.id, '11111111-1111-4111-8111-111111111111');
      expect(book.title, '테스트 도서 A');
      expect(book.author, '테스트 저자');
      expect(book.publisher, '테스트 출판사');
      expect(book.publishedOn, '2026-11-30');
      expect(book.catalogVersion, '2026.11.30-test');
      expect(book.reviewStatus, ReviewStatus.reviewed);
      expect(book.isActive, isTrue);
      expect(book.themes, [EmotionTheme.tiredDay, EmotionTheme.anxiousNight]);
      expect(book.restGoals, [RestGoal.comfort, RestGoal.clearMind]);
      expect(book.genres, ['essay']);
      expect(book.keywords, ['위로', '휴식']);
      expect(book.readingBurden, ReadingBurden.light);
      expect(book.coverAsset, isNull);
    });

    test('normalizes the ISBN to digits only', () {
      expect(Book.fromJson(validBookJson()).isbn, '9780306406157');
    });

    test('accepts null or absent optional fields', () {
      final json = validBookJson()
        ..['publisher'] = null
        ..['publishedOn'] = null
        ..['isbn'] = null
        ..['coverAsset'] = null;
      final absent = validBookJson()
        ..remove('publisher')
        ..remove('publishedOn')
        ..remove('isbn')
        ..remove('coverAsset');

      for (final input in [json, absent]) {
        final book = Book.fromJson(input);
        expect(book.publisher, isNull);
        expect(book.publishedOn, isNull);
        expect(book.isbn, isNull);
        expect(book.coverAsset, isNull);
      }
    });

    test('accepts an empty keyword list', () {
      final book = Book.fromJson(validBookJson()..['keywords'] = <String>[]);

      expect(book.keywords, isEmpty);
    });

    test('toJson round-trips through fromJson', () {
      final book = Book.fromJson(validBookJson());
      final again = Book.fromJson(book.toJson());

      expect(again.toJson(), book.toJson());
      expect(book.toJson()['isbn'], '9780306406157');
      expect(book.toJson()['themes'], ['tired_day', 'anxious_night']);
    });

    test('exposes unmodifiable lists and maps', () {
      final book = Book.fromJson(validBookJson());

      expect(
        () => book.themes.add(EmotionTheme.freshStart),
        throwsUnsupportedError,
      );
      expect(() => book.keywords.add('x'), throwsUnsupportedError);
      expect(
        () => book.recommendationReasons['default'] = 'x',
        throwsUnsupportedError,
      );
    });

    test('prefixes error messages with the given path', () {
      expect(
        () => Book.fromJson(validBookJson()..['title'] = ' ', path: 'books[2]'),
        throwsCatalogFormat('books[2].title'),
      );
    });

    test('rejects input that is not a JSON object', () {
      expect(() => Book.fromJson('book'), throwsCatalogFormat('book'));
      expect(() => Book.fromJson(null), throwsCatalogFormat('book'));
    });

    test('rejects a missing required field', () {
      const required = [
        'id',
        'title',
        'author',
        'catalogVersion',
        'reviewStatus',
        'isActive',
        'themes',
        'restGoals',
        'genres',
        'keywords',
        'readingBurden',
        'summary',
        'recommendationReasons',
      ];
      for (final key in required) {
        expect(
          () => Book.fromJson(validBookJson()..remove(key)),
          throwsCatalogFormat('book.$key'),
          reason: key,
        );
      }
    });

    test('rejects unknown fields so typos are caught', () {
      expect(
        () => Book.fromJson(validBookJson()..['theems'] = <String>[]),
        throwsCatalogFormat('theems'),
      );
    });

    test('rejects an id that is not a canonical UUID', () {
      for (final id in [
        '11111111-1111-4111-8111-11111111111A',
        '11111111111141118111111111111111',
        'not-a-uuid',
      ]) {
        expect(
          () => Book.fromJson(validBookJson()..['id'] = id),
          throwsCatalogFormat('book.id'),
          reason: id,
        );
      }
    });

    test('rejects blank or non-string text fields', () {
      for (final key in ['title', 'author', 'catalogVersion', 'summary']) {
        expect(
          () => Book.fromJson(validBookJson()..[key] = '   '),
          throwsCatalogFormat('book.$key'),
          reason: '$key blank',
        );
        expect(
          () => Book.fromJson(validBookJson()..[key] = 3),
          throwsCatalogFormat('book.$key'),
          reason: '$key type',
        );
      }
      for (final key in ['publisher', 'coverAsset']) {
        expect(
          () => Book.fromJson(validBookJson()..[key] = ''),
          throwsCatalogFormat('book.$key'),
          reason: '$key blank',
        );
      }
    });

    test('rejects an impossible publishedOn date', () {
      expect(
        () => Book.fromJson(validBookJson()..['publishedOn'] = '2026-02-30'),
        throwsCatalogFormat('book.publishedOn'),
      );
    });

    test('rejects an ISBN with a bad checksum', () {
      expect(
        () => Book.fromJson(validBookJson()..['isbn'] = '9780306406158'),
        throwsCatalogFormat('book.isbn'),
      );
    });

    test('rejects an unknown or malformed review status and burden', () {
      expect(
        () => Book.fromJson(validBookJson()..['reviewStatus'] = 'approved'),
        throwsCatalogFormat('book.reviewStatus'),
      );
      expect(
        () => Book.fromJson(validBookJson()..['readingBurden'] = 1),
        throwsCatalogFormat('book.readingBurden'),
      );
      expect(
        () => Book.fromJson(validBookJson()..['isActive'] = 'true'),
        throwsCatalogFormat('book.isActive'),
      );
    });

    test('rejects unknown slugs in themes, restGoals and genres', () {
      expect(
        () => Book.fromJson(validBookJson()..['themes'] = ['tired']),
        throwsCatalogFormat('book.themes[0]'),
      );
      expect(
        () => Book.fromJson(validBookJson()..['restGoals'] = ['comfort', 'x']),
        throwsCatalogFormat('book.restGoals[1]'),
      );
      expect(
        () => Book.fromJson(validBookJson()..['genres'] = ['sf']),
        throwsCatalogFormat('book.genres[0]'),
      );
    });

    test('rejects empty themes, restGoals and genres', () {
      for (final key in ['themes', 'restGoals', 'genres']) {
        expect(
          () => Book.fromJson(validBookJson()..[key] = <String>[]),
          throwsCatalogFormat('book.$key'),
          reason: key,
        );
      }
    });

    test('rejects duplicate or blank list entries', () {
      expect(
        () => Book.fromJson(
          validBookJson()..['themes'] = ['tired_day', 'tired_day'],
        ),
        throwsCatalogFormat('book.themes'),
      );
      expect(
        () => Book.fromJson(validBookJson()..['keywords'] = ['a', 'a']),
        throwsCatalogFormat('book.keywords'),
      );
      expect(
        () => Book.fromJson(validBookJson()..['keywords'] = ['a', ' ']),
        throwsCatalogFormat('book.keywords[1]'),
      );
      expect(
        () => Book.fromJson(validBookJson()..['keywords'] = 'a'),
        throwsCatalogFormat('book.keywords'),
      );
    });
  });

  group('recommendationReasons validation', () {
    test('requires a non-blank default reason', () {
      expect(
        () => Book.fromJson(
          validBookJson()..['recommendationReasons'] = {'theme:tired_day': 'x'},
        ),
        throwsCatalogFormat('default'),
      );
      expect(
        () => Book.fromJson(
          validBookJson()..['recommendationReasons'] = {'default': ' '},
        ),
        throwsCatalogFormat('default'),
      );
    });

    test('rejects a theme key the book is not tagged with', () {
      expect(
        () => Book.fromJson(
          validBookJson()
            ..['recommendationReasons'] = {
              'default': 'd',
              'theme:fresh_start': 'x',
            },
        ),
        throwsCatalogFormat('theme:fresh_start'),
      );
    });

    test('rejects a goal key the book is not tagged with', () {
      expect(
        () => Book.fromJson(
          validBookJson()
            ..['recommendationReasons'] = {'default': 'd', 'goal:courage': 'x'},
        ),
        throwsCatalogFormat('goal:courage'),
      );
    });

    test('rejects unknown prefixes, empty slugs and blank values', () {
      for (final key in ['mood:tired_day', 'theme:', 'goal', 'theme:nope']) {
        expect(
          () => Book.fromJson(
            validBookJson()
              ..['recommendationReasons'] = {'default': 'd', key: 'x'},
          ),
          throwsCatalogFormat(key),
          reason: key,
        );
      }
      expect(
        () => Book.fromJson(
          validBookJson()
            ..['recommendationReasons'] = {
              'default': 'd',
              'theme:tired_day': ' ',
            },
        ),
        throwsCatalogFormat('theme:tired_day'),
      );
    });
  });

  group('Book.reasonFor', () {
    final book = Book.fromJson(validBookJson());

    test('prefers the theme reason when both match', () {
      final reason = book.reasonFor(
        theme: EmotionTheme.tiredDay,
        restGoal: RestGoal.comfort,
      );

      expect(reason.source, ReasonSource.theme);
      expect(reason.text, '지친 하루 끝에 천천히 읽기 좋아요.');
    });

    test('falls back to the goal reason when the theme has none', () {
      final reason = book.reasonFor(
        theme: EmotionTheme.anxiousNight,
        restGoal: RestGoal.comfort,
      );

      expect(reason.source, ReasonSource.restGoal);
      expect(reason.text, '위로가 필요할 때 곁에 두기 좋아요.');
    });

    test('uses the goal reason when no theme is given', () {
      final reason = book.reasonFor(restGoal: RestGoal.comfort);

      expect(reason.source, ReasonSource.restGoal);
    });

    test('falls back to the default reason and says so', () {
      final reason = book.reasonFor(
        theme: EmotionTheme.anxiousNight,
        restGoal: RestGoal.clearMind,
      );

      expect(reason.source, ReasonSource.fallback);
      expect(reason.text, '가볍게 펼쳐 보기 좋은 책이에요.');
    });

    test('uses the default reason when nothing is requested', () {
      final reason = book.reasonFor();

      expect(reason.source, ReasonSource.fallback);
    });
  });

  group('Book.isRecommendable', () {
    test('is true only for reviewed and active books', () {
      bool recommendable(String status, bool active) => Book.fromJson(
        validBookJson()
          ..['reviewStatus'] = status
          ..['isActive'] = active,
      ).isRecommendable;

      expect(recommendable('reviewed', true), isTrue);
      expect(recommendable('reviewed', false), isFalse);
      expect(recommendable('draft', true), isFalse);
      expect(recommendable('rejected', true), isFalse);
    });
  });
}
