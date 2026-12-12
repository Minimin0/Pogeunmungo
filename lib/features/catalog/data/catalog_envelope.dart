import 'dart:convert';

import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/catalog_format_exception.dart';
import '../../../shared/catalog/taxonomy.dart';

/// 카탈로그 JSON 봉투: `{ "catalogVersion": "...", "books": [...] }`.
///
/// 파일 전체가 하나의 버전을 가지며 모든 도서의 `catalogVersion`은 이 값과 같아야
/// 한다. 로컬 JSON이 카탈로그 원본이고 서버 `books`는 FK·버전 검증용이다.
class CatalogEnvelope {
  CatalogEnvelope._(this.catalogVersion, List<Book> books)
    : books = List.unmodifiable(books),
      _byId = {for (final book in books) book.id: book};

  /// 이미 디코딩된 JSON 값을 검증해 만든다. 위반하면 위치가 담긴
  /// [CatalogFormatException]을 던진다.
  factory CatalogEnvelope.parse(Object? json) {
    const path = 'catalog';
    if (json is! Map) {
      throw const CatalogFormatException('$path: JSON 객체여야 합니다');
    }
    for (final key in json.keys) {
      if (key != 'catalogVersion' && key != 'books') {
        throw CatalogFormatException('$path.$key: 알 수 없는 필드입니다');
      }
    }

    final version = json['catalogVersion'];
    if (version is! String || version.trim().isEmpty) {
      throw const CatalogFormatException(
        '$path.catalogVersion: 비어 있지 않은 문자열이어야 합니다',
      );
    }

    final rawBooks = json['books'];
    if (rawBooks is! List) {
      throw const CatalogFormatException('$path.books: 배열이어야 합니다');
    }

    final books = <Book>[];
    final ids = <String>{};
    final isbns = <String>{};
    for (var i = 0; i < rawBooks.length; i++) {
      final where = '$path.books[$i]';
      final book = Book.fromJson(rawBooks[i], path: where);
      if (book.catalogVersion != version) {
        throw CatalogFormatException(
          '$where.catalogVersion: 파일 버전($version)과 달라요 '
          '(${book.catalogVersion})',
        );
      }
      if (!ids.add(book.id)) {
        throw CatalogFormatException('$where.id: 중복된 도서 ID입니다 (${book.id})');
      }
      final isbn = book.isbn;
      if (isbn != null && !isbns.add(isbn)) {
        throw CatalogFormatException('$where.isbn: 중복된 ISBN입니다 ($isbn)');
      }
      books.add(book);
    }
    return CatalogEnvelope._(version, books);
  }

  /// JSON 문자열을 디코딩한 뒤 [parse]한다. 문법 오류도
  /// [CatalogFormatException]으로 통일한다.
  factory CatalogEnvelope.fromJsonString(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (e) {
      throw CatalogFormatException('catalog: JSON을 해석할 수 없습니다 (${e.message})');
    }
    return CatalogEnvelope.parse(decoded);
  }

  /// 제품 번들은 검수되지 않은 도서를 포함할 수 없다. 일반적인 추천 종료로
  /// 비활성화된 reviewed 도서는 기존 책장 열람을 위해 남길 수 있다.
  factory CatalogEnvelope.fromPublicJsonString(String source) {
    final catalog = CatalogEnvelope.fromJsonString(source);
    for (var i = 0; i < catalog.books.length; i++) {
      if (catalog.books[i].reviewStatus != ReviewStatus.reviewed) {
        throw CatalogFormatException(
          'catalog.books[$i].reviewStatus: 공개 카탈로그에는 검수 완료 도서만 허용됩니다',
        );
      }
    }
    return catalog;
  }

  final String catalogVersion;
  final List<Book> books;
  final Map<String, Book> _byId;

  Book? byId(String id) => _byId[id];

  /// 공개 조회에서는 draft/rejected를 숨긴다. 비활성 reviewed 도서는
  /// 기존 책장 상세 화면에서만 사용하며 신규 탐색 목록에는 넣지 않는다.
  Book? publicById(String id) {
    final book = _byId[id];
    return book?.reviewStatus == ReviewStatus.reviewed ? book : null;
  }

  /// 신규 책장 저장은 현재 추천·탐색 가능한 도서만 허용한다.
  Book? saveableById(String id) {
    final book = publicById(id);
    return book?.isRecommendable == true ? book : null;
  }

  /// 신규 추천·검색·서가 후보. 일반 비활성 도서는 [publicById]로만
  /// 기존 책장 상세에서 찾을 수 있다.
  List<Book> get recommendableBooks => [
    for (final book in books)
      if (book.isRecommendable) book,
  ];
}
