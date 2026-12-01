/// 카탈로그 JSON이 스키마를 어길 때 던진다. 메시지는 `books[2].title`처럼
/// 문제 위치를 포함한다. 번들 데이터 오류는 개발 중에 바로 드러나야 하므로 예외로 둔다.
class CatalogFormatException extends FormatException {
  const CatalogFormatException(super.message);

  @override
  String toString() => 'CatalogFormatException: $message';
}
