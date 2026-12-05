// 검수 도서 목록 초안(assets/data/books.reviewed.json)이 카탈로그 계약을 지키는지
// 확인한다. 2026-12-05 노대영이 15권의 서지 정보를 직접 확인해 모두 reviewed로
// 바꿨다. 표지 권리는 확인 전이라 대체 표지를 쓴다. 최민의 교차 검토 전 상태이다.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/catalog/data/catalog_envelope.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';

void main() {
  final file = File('assets/data/books.reviewed.json');

  late CatalogEnvelope catalog;

  setUpAll(() {
    catalog = CatalogEnvelope.fromJsonString(file.readAsStringSync());
  });

  test('초안 파일은 카탈로그 계약을 지킨다', () {
    expect(catalog.catalogVersion, '2026.12.05-v1');
    expect(catalog.books, hasLength(15));
  });

  test('모든 도서는 검수를 마쳐(reviewed) 추천 대상이다', () {
    for (final book in catalog.books) {
      expect(book.reviewStatus, ReviewStatus.reviewed, reason: book.title);
    }
    expect(catalog.recommendableBooks, hasLength(15));
  });

  test('모든 도서에 ISBN이 있고 서로 다르다', () {
    final isbns = [for (final book in catalog.books) book.isbn];
    expect(isbns, everyElement(isNotNull));
    expect(isbns.toSet(), hasLength(isbns.length));
  });

  test('감정 테마마다 3권 이상이다', () {
    for (final theme in EmotionTheme.values) {
      final count = catalog.books.where((b) => b.themes.contains(theme)).length;
      expect(count, greaterThanOrEqualTo(3), reason: theme.slug);
    }
  });

  test('휴식 목적마다 2권 이상이다', () {
    for (final goal in RestGoal.values) {
      final count = catalog.books
          .where((b) => b.restGoals.contains(goal))
          .length;
      expect(count, greaterThanOrEqualTo(2), reason: goal.slug);
    }
  });

  test('감정 테마마다 읽기 가벼운 책이 1권 이상이다', () {
    for (final theme in EmotionTheme.values) {
      final light = catalog.books.where(
        (b) =>
            b.themes.contains(theme) && b.readingBurden == ReadingBurden.light,
      );
      expect(light, isNotEmpty, reason: theme.slug);
    }
  });

  test('감정 테마마다 소설이나 에세이 같은 이야기형 책이 1권 이상이다', () {
    for (final theme in EmotionTheme.values) {
      final story = catalog.books.where(
        (b) =>
            b.themes.contains(theme) &&
            (b.genres.contains('novel') || b.genres.contains('essay')),
      );
      expect(story, isNotEmpty, reason: theme.slug);
    }
  });

  test('모든 도서는 한국어로 쓰인 한국 저자의 원작이다', () {
    final hangulName = RegExp(r'^[가-힣]+( [가-힣]+)*$');
    final hasHangul = RegExp(r'[가-힣]');
    for (final book in catalog.books) {
      expect(hangulName.hasMatch(book.author), isTrue, reason: book.title);
      expect(hasHangul.hasMatch(book.title), isTrue, reason: book.title);
      expect(hasHangul.hasMatch(book.summary), isTrue, reason: book.title);
      // 한국 출판 도서는 ISBN이 978-89 또는 979-11로 시작한다.
      expect(book.isbn, matches(RegExp(r'^(97889|97911)')), reason: book.title);
    }
  });

  test('표지 이미지는 권리 확인 전이라 쓰지 않는다', () {
    for (final book in catalog.books) {
      expect(book.coverAsset, isNull, reason: book.title);
    }
  });

  test('출간일은 모두 채워져 있고 검수일(2026-12-05)을 넘지 않는다', () {
    for (final book in catalog.books) {
      expect(book.publishedOn, isNotNull, reason: book.title);
      // YYYY-MM-DD는 문자열 비교가 날짜 비교와 같다.
      expect(
        book.publishedOn!.compareTo('2026-12-05'),
        lessThanOrEqualTo(0),
        reason: book.title,
      );
    }
  });

  test('소개문과 추천 이유는 비어 있지 않고 의료적 효능을 주장하지 않는다', () {
    const banned = ['치료', '치유', '완치', '진단', '처방'];
    for (final book in catalog.books) {
      final texts = [book.summary, ...book.recommendationReasons.values];
      for (final text in texts) {
        expect(text.trim(), isNotEmpty, reason: book.title);
        for (final word in banned) {
          expect(text, isNot(contains(word)), reason: '${book.title}: $word');
        }
      }
    }
  });

  test('모든 도서가 태그된 감정 테마마다 맞춤 이유를 가진다', () {
    for (final book in catalog.books) {
      for (final theme in book.themes) {
        final reason = book.reasonFor(theme: theme);
        expect(reason.source, ReasonSource.theme, reason: book.title);
      }
    }
  });
}
