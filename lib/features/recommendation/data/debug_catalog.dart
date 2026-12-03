import 'dart:convert';

import '../../catalog/data/local_catalog_repository.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../../../shared/catalog/book.dart';

const debugCatalogVersion = '2026.12.01-debug';

/// assert 본문은 릴리스에서 제거된다. 합성 도서는 서버·제품 번들에 넣지 않는다.
List<Book> debugCatalogBooks() {
  var books = <Book>[];
  assert(() {
    final first = <String, Object?>{
      'id': '11111111-1111-4111-8111-111111111111',
      'title': '합성 도서: 쉬어가는 페이지',
      'author': '테스트 저자',
      'publisher': null,
      'publishedOn': null,
      'isbn': null,
      'catalogVersion': debugCatalogVersion,
      'reviewStatus': 'reviewed',
      'isActive': true,
      'themes': ['tired_day', 'anxious_night'],
      'restGoals': ['comfort', 'clear_mind'],
      'genres': ['essay'],
      'keywords': <String>[],
      'readingBurden': 'light',
      'summary': '실제 출판물이 아닌 개발용 합성 도서입니다.',
      'recommendationReasons': {
        'default': '부담 없이 펼쳐 볼 수 있는 이야기예요.',
        'theme:tired_day': '지친 하루 끝에 천천히 읽기 좋아요.',
        'goal:comfort': '위로가 필요할 때 곁에 두기 좋아요.',
      },
      'coverAsset': null,
    };
    final second = <String, Object?>{
      ...first,
      'id': '22222222-2222-4222-8222-222222222222',
      'title': '합성 도서: 새로운 장',
      'themes': ['fresh_start'],
      'restGoals': ['courage', 'light_rest'],
      'recommendationReasons': {'default': '가볍게 시작하기 좋은 이야기예요.'},
    };
    books = [Book.fromJson(first), Book.fromJson(second)];
    return true;
  }());
  return books;
}

/// 합성 추천의 세션 이력 조회 전용. 릴리스에는 도서가 들어가지 않는다.
CatalogRepository debugHistoryCatalog() => LocalCatalogRepository(
  loader: () async => jsonEncode({
    'catalogVersion': debugCatalogVersion,
    'books': [for (final book in debugCatalogBooks()) book.toJson()],
  }),
);
