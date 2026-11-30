import 'dart:convert';

import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/catalog_format_exception.dart';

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

  final String catalogVersion;
  final List<Book> books;
  final Map<String, Book> _byId;

  Book? byId(String id) => _byId[id];

  /// 신규 추천 후보. 비활성 도서는 [byId]로는 계속 찾을 수 있다.
  List<Book> get recommendableBooks => [
    for (final book in books)
      if (book.isRecommendable) book,
  ];
}
