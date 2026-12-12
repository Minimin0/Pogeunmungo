import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/bookshelf/domain/bookshelf_item.dart';
import 'package:pogeunmungo/features/catalog/data/catalog_envelope.dart';
import 'package:pogeunmungo/shared/catalog/catalog_format_exception.dart';

import '../../support/catalog_json.dart';

Matcher throwsCatalogFormat(String messagePart) => throwsA(
  isA<CatalogFormatException>().having(
    (e) => e.message,
    'message',
    contains(messagePart),
  ),
);

Map<String, Object?> envelopeJson({
  String version = '2026.11.30-test',
  List<Object?>? books,
}) => {
  'catalogVersion': version,
  'books': books ?? [validBookJson(), secondBookJson()],
};

void main() {
  group('CatalogEnvelope.parse', () {
    test('parses the version and every book in order', () {
      final catalog = CatalogEnvelope.parse(envelopeJson());

      expect(catalog.catalogVersion, '2026.11.30-test');
      expect(catalog.books.map((b) => b.title), ['테스트 도서 A', '테스트 도서 B']);
    });

    test('accepts an empty book list', () {
      final catalog = CatalogEnvelope.parse(envelopeJson(books: const []));

      expect(catalog.books, isEmpty);
    });

    test('exposes an unmodifiable book list', () {
      final catalog = CatalogEnvelope.parse(envelopeJson());

      expect(() => catalog.books.clear(), throwsUnsupportedError);
    });

    test('finds a book by id and returns null for an unknown id', () {
      final catalog = CatalogEnvelope.parse(envelopeJson());

      expect(
        catalog.byId('22222222-2222-4222-8222-222222222222')?.title,
        '테스트 도서 B',
      );
      expect(catalog.byId('99999999-9999-4999-8999-999999999999'), isNull);
    });

    test('rejects input that is not a JSON object', () {
      expect(() => CatalogEnvelope.parse([]), throwsCatalogFormat('catalog'));
      expect(() => CatalogEnvelope.parse(null), throwsCatalogFormat('catalog'));
    });

    test('rejects unknown top-level fields', () {
      expect(
        () => CatalogEnvelope.parse(envelopeJson()..['bookz'] = <Object?>[]),
        throwsCatalogFormat('bookz'),
      );
    });

    test('rejects a missing or blank catalogVersion', () {
      expect(
        () => CatalogEnvelope.parse(envelopeJson()..remove('catalogVersion')),
        throwsCatalogFormat('catalog.catalogVersion'),
      );
      expect(
        () => CatalogEnvelope.parse(envelopeJson(version: ' ')),
        throwsCatalogFormat('catalog.catalogVersion'),
      );
    });

    test('rejects books that is not a list', () {
      expect(
        () => CatalogEnvelope.parse(envelopeJson()..['books'] = 'x'),
        throwsCatalogFormat('catalog.books'),
      );
    });

    test('rejects a book whose version differs from the file version', () {
      final json = envelopeJson(
        books: [
          validBookJson(),
          secondBookJson(catalogVersion: 'older-version'),
        ],
      );

      expect(
        () => CatalogEnvelope.parse(json),
        throwsCatalogFormat('catalog.books[1].catalogVersion'),
      );
    });

    test('reports book field errors with the book index', () {
      final json = envelopeJson(
        books: [validBookJson(), secondBookJson()..['title'] = ' '],
      );

      expect(
        () => CatalogEnvelope.parse(json),
        throwsCatalogFormat('catalog.books[1].title'),
      );
    });

    test('rejects duplicate book ids', () {
      final json = envelopeJson(books: [validBookJson(), validBookJson()]);

      expect(
        () => CatalogEnvelope.parse(json),
        throwsCatalogFormat('catalog.books[1].id'),
      );
    });

    test('rejects duplicate ISBNs but allows several null ISBNs', () {
      final sameIsbn = secondBookJson()..['isbn'] = '9780306406157';
      expect(
        () => CatalogEnvelope.parse(
          envelopeJson(books: [validBookJson(), sameIsbn]),
        ),
        throwsCatalogFormat('catalog.books[1].isbn'),
      );

      final third = validBookJson(id: '33333333-3333-4333-8333-333333333333')
        ..['isbn'] = null;
      expect(
        CatalogEnvelope.parse(envelopeJson(books: [secondBookJson(), third]))
            .books,
        hasLength(2),
      );
    });
  });

  group('CatalogEnvelope.fromJsonString', () {
    test('decodes and parses a JSON document', () {
      final catalog = CatalogEnvelope.fromJsonString(
        jsonEncode(envelopeJson()),
      );

      expect(catalog.books, hasLength(2));
    });

    test('wraps malformed JSON in a CatalogFormatException', () {
      expect(
        () => CatalogEnvelope.fromJsonString('{not json'),
        throwsCatalogFormat('catalog'),
      );
    });
  });

  group('public catalog boundary', () {
    test('rejects draft and rejected books in a product bundle', () {
      for (final status in ['draft', 'rejected']) {
        final source = jsonEncode(
          envelopeJson(books: [validBookJson()..['reviewStatus'] = status]),
        );
        expect(
          () => CatalogEnvelope.fromPublicJsonString(source),
          throwsCatalogFormat('catalog.books[0].reviewStatus'),
          reason: status,
        );
      }
    });

    test('keeps reviewed retired books out of new discovery and saving', () {
      final retired = secondBookJson()..['isActive'] = false;
      final catalog = CatalogEnvelope.fromPublicJsonString(
        jsonEncode(envelopeJson(books: [validBookJson(), retired])),
      );
      final retiredId = retired['id']! as String;

      expect(catalog.recommendableBooks.map((b) => b.id), [
        '11111111-1111-4111-8111-111111111111',
      ]);
      expect(catalog.publicById(retiredId)?.isRecommendable, isFalse);
      expect(catalog.saveableById(retiredId), isNull);
      expect(
        catalog.saveableById('11111111-1111-4111-8111-111111111111'),
        isNotNull,
      );

      final saved = BookshelfItem(
        bookId: retiredId,
        savedAt: DateTime.utc(2026, 11, 30),
      );
      expect(catalog.publicById(saved.bookId)?.isActive, isFalse);
    });

    test('public lookup hides unreviewed books in development fixtures', () {
      final catalog = CatalogEnvelope.fromJsonString(
        File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
      );

      expect(
        catalog.publicById('44444444-4444-4444-8444-444444444444'),
        isNull,
      );
      expect(
        catalog.publicById('33333333-3333-4333-8333-333333333333'),
        isNotNull,
      );
    });
  });

  group('synthetic fixture', () {
    final catalog = CatalogEnvelope.fromJsonString(
      File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
    );

    test('parses four synthetic books under one version', () {
      expect(catalog.catalogVersion, '2026.11.30-synthetic');
      expect(catalog.books, hasLength(4));
      expect(
        catalog.books.every((b) => b.catalogVersion == catalog.catalogVersion),
        isTrue,
      );
    });

    test('recommends only reviewed and active books', () {
      expect(catalog.recommendableBooks.map((b) => b.id), [
        '11111111-1111-4111-8111-111111111111',
        '22222222-2222-4222-8222-222222222222',
      ]);
    });

    test('keeps a retired book readable by id for existing shelves', () {
      final retired = catalog.byId('33333333-3333-4333-8333-333333333333');

      expect(retired, isNotNull);
      expect(retired!.isActive, isFalse);
      expect(retired.isRecommendable, isFalse);
    });
  });
}
