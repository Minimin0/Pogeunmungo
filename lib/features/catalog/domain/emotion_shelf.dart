import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/taxonomy.dart';

/// 감정 서가: [theme]이 태그된 도서를 입력 순서대로 모은다.
///
/// 신규 추천 대상이 아닌 도서(비활성·미검수)를 서가에서 빼려면 호출 측이
/// `CatalogEnvelope.recommendableBooks`처럼 걸러서 넘긴다.
List<Book> emotionShelf(Iterable<Book> books, EmotionTheme theme) => [
  for (final book in books)
    if (book.themes.contains(theme)) book,
];

/// 모든 감정 테마의 서가. 도서가 없는 테마도 빈 목록으로 포함하며 키는
/// [EmotionTheme] 선언 순서다. 한 도서가 여러 테마에 태그되면 각 서가에 모두 나온다.
Map<EmotionTheme, List<Book>> emotionShelves(Iterable<Book> books) {
  final list = books.toList();
  return {
    for (final theme in EmotionTheme.values) theme: emotionShelf(list, theme),
  };
}
