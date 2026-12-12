import '../../../shared/catalog/book.dart';
import 'search_text.dart';

/// 제목·저자·키워드로 도서를 로컬 검색한다.
///
/// - 검색어와 대상 모두 [normalizeSearchText]로 정규화한다(한글 조합, 대소문자,
///   공백). 일치는 부분 문자열이며 정규식으로 해석하지 않는다.
/// - 검색어를 공백으로 나눈 **모든 단어**가 제목·저자·키워드 중 어딘가에 일치해야
///   한다(AND).
/// - 점수: 단어마다 제목 3, 저자 2, 키워드 1 중 가장 높은 값을 더한다. 점수가
///   높은 순이며 같으면 입력 순서를 유지한다.
/// - 빈 검색어는 빈 목록이다. 초성 검색은 지원하지 않는다(P0 제외).
///
/// 신규 추천 대상이 아닌 도서(비활성·미검수)를 빼려면 호출 측이
/// `CatalogEnvelope.recommendableBooks`처럼 걸러서 넘긴다.
List<Book> searchBooks(Iterable<Book> books, String query) {
  final tokens = normalizeSearchText(query)
      .split(' ')
      .where((token) => token.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return [];

  final matches = <_Match>[];
  var index = 0;
  for (final book in books) {
    final score = _score(book, tokens);
    if (score > 0) matches.add(_Match(book, score, index));
    index++;
  }
  matches.sort((a, b) {
    if (a.score != b.score) return b.score.compareTo(a.score);
    return a.index.compareTo(b.index);
  });
  return [for (final match in matches) match.book];
}

/// 모든 단어가 일치하면 점수 합, 하나라도 못 찾으면 0.
int _score(Book book, List<String> tokens) {
  final title = normalizeSearchText(book.title);
  final author = normalizeSearchText(book.author);
  final keywords = [for (final k in book.keywords) normalizeSearchText(k)];
  var total = 0;
  for (final token in tokens) {
    final int best;
    if (title.contains(token)) {
      best = 3;
    } else if (author.contains(token)) {
      best = 2;
    } else if (keywords.any((keyword) => keyword.contains(token))) {
      best = 1;
    } else {
      return 0;
    }
    total += best;
  }
  return total;
}

class _Match {
  const _Match(this.book, this.score, this.index);

  final Book book;
  final int score;
  final int index;
}
