import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/catalog/domain/emotion_shelf.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';

import '../../support/catalog_json.dart';

int _n = 0;

Book book(String title, List<String> themes) {
  _n++;
  final id = '${_n.toString().padLeft(8, '0')}-0000-4000-8000-000000000000';
  return Book.fromJson(
    validBookJson(id: id)
      ..['isbn'] = null
      ..['title'] = title
      ..['themes'] = themes
      ..['recommendationReasons'] = {'default': '기본 이유'},
  );
}

List<String> titles(List<Book> books) => [for (final b in books) b.title];

void main() {
  final tired = book('지친 책 1', ['tired_day']);
  final anxious = book('불안 책', ['anxious_night']);
  final both = book('둘 다 책', ['tired_day', 'anxious_night']);
  final tired2 = book('지친 책 2', ['tired_day']);
  final all = [tired, anxious, both, tired2];

  group('emotionShelf', () {
    test('lists the books tagged with the theme in catalog order', () {
      expect(titles(emotionShelf(all, EmotionTheme.tiredDay)), [
        '지친 책 1',
        '둘 다 책',
        '지친 책 2',
      ]);
    });

    test('is empty for a theme no book has', () {
      expect(emotionShelf(all, EmotionTheme.freshStart), isEmpty);
    });

    test('returns a new list', () {
      final input = [tired];
      final shelf = emotionShelf(input, EmotionTheme.tiredDay);

      expect(identical(shelf, input), isFalse);
    });
  });

  group('emotionShelves', () {
    test('has an entry for every theme in enum order, even when empty', () {
      final shelves = emotionShelves(all);

      expect(shelves.keys.toList(), EmotionTheme.values);
      expect(shelves[EmotionTheme.freshStart], isEmpty);
      expect(shelves[EmotionTheme.hardRelationships], isEmpty);
    });

    test('puts a book on every shelf it is tagged for', () {
      final shelves = emotionShelves(all);

      expect(titles(shelves[EmotionTheme.tiredDay]!), [
        '지친 책 1',
        '둘 다 책',
        '지친 책 2',
      ]);
      expect(titles(shelves[EmotionTheme.anxiousNight]!), ['불안 책', '둘 다 책']);
    });

    test('works for an empty catalog', () {
      final shelves = emotionShelves(const []);

      expect(shelves.length, EmotionTheme.values.length);
      expect(shelves.values.every((s) => s.isEmpty), isTrue);
    });
  });
}
