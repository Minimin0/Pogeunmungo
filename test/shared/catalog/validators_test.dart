import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/shared/catalog/validators.dart';

void main() {
  group('isCanonicalUuid', () {
    test('accepts lowercase hyphenated UUIDs', () {
      expect(isCanonicalUuid('11111111-1111-4111-8111-111111111111'), isTrue);
      expect(isCanonicalUuid('0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d'), isTrue);
    });

    test('rejects other representations', () {
      expect(isCanonicalUuid('11111111-1111-4111-8111-11111111111A'), isFalse);
      expect(isCanonicalUuid('11111111111141118111111111111111'), isFalse);
      expect(
        isCanonicalUuid('{11111111-1111-4111-8111-111111111111}'),
        isFalse,
      );
      expect(isCanonicalUuid('11111111-1111-4111-8111-11111111111'), isFalse);
      expect(isCanonicalUuid(' 11111111-1111-4111-8111-111111111111'), isFalse);
      expect(isCanonicalUuid('zzzzzzzz-1111-4111-8111-111111111111'), isFalse);
      expect(isCanonicalUuid(''), isFalse);
    });
  });

  group('isValidIsoDate', () {
    test('accepts real calendar dates', () {
      expect(isValidIsoDate('2026-11-30'), isTrue);
      expect(isValidIsoDate('2024-02-29'), isTrue);
    });

    test('rejects impossible or malformed dates', () {
      expect(isValidIsoDate('2026-02-30'), isFalse);
      expect(isValidIsoDate('2025-02-29'), isFalse);
      expect(isValidIsoDate('2026-13-01'), isFalse);
      expect(isValidIsoDate('2026-00-10'), isFalse);
      expect(isValidIsoDate('2026-2-3'), isFalse);
      expect(isValidIsoDate('2026-11-30T00:00:00Z'), isFalse);
      expect(isValidIsoDate('20261130'), isFalse);
      expect(isValidIsoDate(''), isFalse);
    });
  });

  group('normalizeIsbn', () {
    test('strips hyphens and spaces from valid ISBN-13', () {
      expect(normalizeIsbn('978-0-306-40615-7'), '9780306406157');
      expect(normalizeIsbn('978 0306406157'), '9780306406157');
    });

    test('accepts valid ISBN-10 including an X check digit', () {
      expect(normalizeIsbn('0-306-40615-2'), '0306406152');
      expect(normalizeIsbn('0-8044-2957-X'), '080442957X');
      expect(normalizeIsbn('0-8044-2957-x'), '080442957X');
    });

    test('rejects bad checksums, lengths and characters', () {
      expect(normalizeIsbn('9780306406158'), isNull);
      expect(normalizeIsbn('0306406153'), isNull);
      expect(normalizeIsbn('978030640615'), isNull);
      expect(normalizeIsbn('97803064061X7'), isNull);
      expect(normalizeIsbn('abcdefghij'), isNull);
      expect(normalizeIsbn(''), isNull);
    });
  });
}
