// 서버 books 시드(supabase/seeds/books_reviewed.sql)가 번들 카탈로그와 어긋나지
// 않는지 확인한다. 시드는 tool/generate_books_seed.py가 만든 파일이며 JSON을 고치면
// 다시 생성해야 한다.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/catalog/data/catalog_envelope.dart';

void main() {
  final catalog = CatalogEnvelope.fromJsonString(
    File('assets/data/books.reviewed.json').readAsStringSync(),
  );
  final seed = File('supabase/seeds/books_reviewed.sql').readAsStringSync();

  test('시드는 검수된 모든 도서를 같은 ID·ISBN·catalogVersion으로 담는다', () {
    expect(catalog.recommendableBooks, isNotEmpty);
    for (final book in catalog.recommendableBooks) {
      expect(seed, contains("'${book.id}'"), reason: book.title);
      expect(seed, contains("'${book.isbn}'"), reason: book.title);
    }
    expect(seed, contains("'${catalog.catalogVersion}'"));
    expect(
      RegExp(r"^  \('", multiLine: true).allMatches(seed).length,
      catalog.recommendableBooks.length,
    );
  });

  test('시드를 다시 적용해도 철회 상태를 되살리지 않는다', () {
    expect(seed, isNot(contains('withdrawn_at = ')));
    expect(seed, isNot(contains('withdrawn_reason = ')));
    // 일반 비활성화·검수 상태 변경도 재실행으로 되돌리지 않는다.
    expect(seed, isNot(contains('is_active = excluded')));
    expect(seed, isNot(contains('review_status = excluded')));
    expect(seed, contains('on conflict (id) do update'));
  });

  test('시드는 검수 전 도서를 담지 않는다', () {
    expect(seed, isNot(contains("'draft'")));
    expect(seed, isNot(contains("'rejected'")));
  });
}
