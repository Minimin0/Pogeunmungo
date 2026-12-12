/// 외부 서지 API(카카오 책 검색)가 돌려준 도서 한 권.
///
/// 검수 카탈로그의 `Book`과 다르다. 검수·감정 태그·고정 ID가 없으므로 **추천에 쓰지
/// 않고** 직접 검색 결과 표시에만 쓴다. 외부 데이터는 약관상 영구 저장할 수 없어서
/// 책장·파일·서버에 저장하지 않는다(화면에 보여 주는 동안만 메모리에 둔다).
///
/// 출판사 소개 문구(`contents`)와 가격은 가져오지 않는다.
class ExternalBook {
  ExternalBook({
    required this.title,
    required List<String> authors,
    this.publisher,
    this.isbn10,
    this.isbn13,
    this.publishedDate,
    this.thumbnailUrl,
    this.detailUrl,
  }) : authors = List.unmodifiable(authors);

  final String title;
  final List<String> authors;
  final String? publisher;

  /// 체크섬이 맞는 값만 담는다. 없으면 null.
  final String? isbn10;
  final String? isbn13;

  /// `yyyy-MM-dd`. 해석하지 못하면 null.
  final String? publishedDate;

  /// https 주소만 담는다(iOS는 http를 기본 차단한다).
  final String? thumbnailUrl;
  final String? detailUrl;

  /// 대표 ISBN. ISBN-13을 우선한다.
  String? get isbn => isbn13 ?? isbn10;

  @override
  String toString() => 'ExternalBook($title, ${authors.join(', ')})';
}

/// 검색 결과 한 쪽.
class ExternalBookPage {
  ExternalBookPage({
    required List<ExternalBook> books,
    required this.hasMore,
    required this.totalCount,
  }) : books = List.unmodifiable(books);

  final List<ExternalBook> books;

  /// 다음 쪽이 있는지.
  final bool hasMore;

  /// 노출 가능한 전체 건수(중복 제외).
  final int totalCount;
}
