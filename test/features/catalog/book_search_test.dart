import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/catalog/domain/book_search.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';

import '../../support/catalog_json.dart';

int _n = 0;

/// 합성 도서. [id]는 호출마다 달라진다.
Book book({
  required String title,
  String author = '저자',
  List<String> keywords = const [],
}) {
  _n++;
  final id = '${_n.toString().padLeft(8, '0')}-0000-4000-8000-000000000000';
  return Book.fromJson(
    validBookJson(id: id)
      ..['isbn'] = null
      ..['title'] = title
      ..['author'] = author
      ..['keywords'] = keywords,
  );
}

List<String> titles(List<Book> books) => [for (final b in books) b.title];

void main() {
  final warm = book(title: '포근한 하루', author: '김서점', keywords: ['위로']);
  final night = book(title: '불안한 밤', author: '이책방', keywords: ['포근함', '수면']);
  final tea = book(title: '차 한 잔의 시간', author: '포근 작가', keywords: ['차']);
  final english = book(title: 'The Quiet Shop', author: 'Anna Kim');
  final all = [warm, night, tea, english];

  group('searchBooks', () {
    test('matches a title substring', () {
      expect(titles(searchBooks(all, '하루')), ['포근한 하루']);
    });

    test('matches an author', () {
      expect(titles(searchBooks(all, '이책방')), ['불안한 밤']);
    });

    test('matches a keyword', () {
      expect(titles(searchBooks(all, '수면')), ['불안한 밤']);
    });

    test('ignores Latin case', () {
      expect(titles(searchBooks(all, 'quiet')), ['The Quiet Shop']);
      expect(titles(searchBooks(all, 'ANNA')), ['The Quiet Shop']);
    });

    test('normalizes whitespace in the query', () {
      expect(titles(searchBooks(all, '  포근한   하루 ')), ['포근한 하루']);
    });

    test('a decomposed query matches composed text', () {
      // '하루'를 자모(ㅎㅏ ㄹㅜ)로 풀어 쓴 입력도 조합형 제목과 일치해야 한다.
      const decomposed = '하루';

      expect(titles(searchBooks(all, decomposed)), ['포근한 하루']);
    });

    test('requires every word of the query (AND)', () {
      expect(titles(searchBooks(all, '포근한 김서점')), ['포근한 하루']);
      expect(searchBooks(all, '포근한 이책방'), isEmpty);
    });

    test('returns nothing for a blank query', () {
      expect(searchBooks(all, ''), isEmpty);
      expect(searchBooks(all, '   '), isEmpty);
    });

    test('returns nothing when no book matches', () {
      expect(searchBooks(all, '없는책'), isEmpty);
    });

    test('treats regular expression characters literally', () {
      expect(searchBooks(all, '(.*)'), isEmpty);
      expect(searchBooks(all, '['), isEmpty);
    });

    test('ranks title matches before author and keyword matches', () {
      // '포근': warm은 제목, tea는 저자(포근 작가), night는 키워드(포근함)로 일치한다.
      expect(titles(searchBooks(all, '포근')), ['포근한 하루', '차 한 잔의 시간', '불안한 밤']);
    });

    test('keeps catalog order for equal scores', () {
      final a = book(title: '가 이야기');
      final b = book(title: '나 이야기');
      final c = book(title: '다 이야기');

      expect(titles(searchBooks([a, b, c], '이야기')), [
        '가 이야기',
        '나 이야기',
        '다 이야기',
      ]);
      expect(titles(searchBooks([c, a, b], '이야기')), [
        '다 이야기',
        '가 이야기',
        '나 이야기',
      ]);
    });

    test('keeps catalog order for many equal scores (large list)', () {
      // 작은 리스트는 정렬이 우연히 안정적이라 보조 키가 필요한지 가려지지 않는다.
      final many = [
        for (var i = 0; i < 200; i++)
          book(title: '이야기 ${i.toString().padLeft(3, '0')}'),
      ];

      expect(titles(searchBooks(many, '이야기')), titles(many));
    });

    test('returns a new list and does not modify the input', () {
      final input = [warm, night];
      final result = searchBooks(input, '밤');

      expect(identical(result, input), isFalse);
      expect(titles(input), ['포근한 하루', '불안한 밤']);
    });
  });
}
