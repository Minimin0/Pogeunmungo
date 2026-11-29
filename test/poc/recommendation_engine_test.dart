import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/poc/recommendation/recommendation_engine.dart';

const books = <PocBook>[
  PocBook(
    id: 'V-A',
    catalogVersion: 'test-1',
    reviewed: true,
    tags: {'tired', 'rest'},
    burden: 0,
  ),
  PocBook(
    id: 'V-B',
    catalogVersion: 'test-1',
    reviewed: true,
    tags: {'tired', 'rest'},
    burden: 1,
  ),
  PocBook(
    id: 'V-C',
    catalogVersion: 'test-1',
    reviewed: false,
    tags: {'tired', 'rest'},
    burden: 0,
  ),
  PocBook(
    id: 'V-D',
    catalogVersion: 'test-2',
    reviewed: true,
    tags: {'tired', 'rest'},
    burden: 0,
  ),
];

const request = PocRequest(
  catalogVersion: 'test-1',
  currentTag: 'tired',
  purposeTag: 'rest',
  maxBurden: 1,
);

void main() {
  const engine = RecommendationEngine();

  test('weighted score, reason, deterministic tie and repeat', () {
    final first = engine.recommend(books, request)!;
    expect(first.book.id, 'V-A');
    expect(first.score, 5);
    expect(first.reason, contains('현재 선택한 상태와 원하는 휴식 방향'));
    expect(engine.recommend(books.reversed.toList(), request)!.book.id, 'V-A');
  });

  test('re-recommendation excludes prior IDs and exhausts candidates', () {
    final second = engine.recommend(
      books,
      const PocRequest(
        catalogVersion: 'test-1',
        currentTag: 'tired',
        purposeTag: 'rest',
        maxBurden: 1,
        excludedIds: {'V-A'},
      ),
    );
    expect(second!.book.id, 'V-B');
    expect(
      engine.recommend(
        books,
        const PocRequest(
          catalogVersion: 'test-1',
          currentTag: 'tired',
          purposeTag: 'rest',
          maxBurden: 1,
          excludedIds: {'V-A', 'V-B'},
        ),
      ),
      isNull,
    );
  });

  test('filters burden, version and unreviewed books', () {
    expect(
      engine.recommend(
        books,
        const PocRequest(
          catalogVersion: 'test-1',
          currentTag: 'tired',
          purposeTag: 'rest',
          maxBurden: 0,
          excludedIds: {'V-A'},
        ),
      ),
      isNull,
    );
    expect(
      engine
          .recommend(
            books,
            const PocRequest(
              catalogVersion: 'test-2',
              currentTag: 'tired',
              purposeTag: 'rest',
              maxBurden: 0,
            ),
          )!
          .book
          .id,
      'V-D',
    );
    expect(
      engine
          .recommend(
            books,
            const PocRequest(
              catalogVersion: 'test-1',
              currentTag: 'unknown',
              purposeTag: 'rest',
              maxBurden: 1,
            ),
          )!
          .score,
      2,
    );
  });

  test('empty catalog and no matching tags yield no result', () {
    expect(engine.recommend([], request), isNull);
    expect(
      engine.recommend(
        books,
        const PocRequest(
          catalogVersion: 'test-1',
          currentTag: 'other',
          purposeTag: 'unknown',
          maxBurden: 1,
        ),
      ),
      isNull,
    );
  });

  test('rejects invalid request and malformed catalog', () {
    expect(
      () => engine.recommend(
        books,
        const PocRequest(
          catalogVersion: '',
          currentTag: 'tired',
          purposeTag: 'rest',
          maxBurden: 1,
        ),
      ),
      throwsArgumentError,
    );
    expect(
      () => engine.recommend(
        books,
        const PocRequest(
          catalogVersion: 'test-1',
          currentTag: 'tired',
          purposeTag: 'rest',
          maxBurden: 3,
        ),
      ),
      throwsArgumentError,
    );
    expect(
      () => engine.recommend([...books, books.first], request),
      throwsArgumentError,
    );
  });
}
