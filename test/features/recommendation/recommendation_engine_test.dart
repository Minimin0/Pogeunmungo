import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/recommendation/domain/recommendation_engine.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';

import '../../support/catalog_json.dart';

void main() {
  const engine = RecommendationEngine();
  const version = '2026.11.30-test';
  const otherId = '22222222-2222-4222-8222-222222222222';

  test('selects one reviewed active matching book with a catalog reason', () {
    final first = Book.fromJson(validBookJson());
    final second = Book.fromJson(secondBookJson());
    final result = engine.recommend(
      books: [first, second],
      catalogVersion: version,
      theme: EmotionTheme.tiredDay,
      restGoal: RestGoal.comfort,
    );

    expect(result.isSuccess, isTrue);
    expect(result.valueOrNull?.book.id, first.id);
    expect(
      result.valueOrNull?.reason.text,
      first.reasonFor(theme: EmotionTheme.tiredDay).text,
    );
    expect(result.valueOrNull?.reason.source, ReasonSource.theme);
    expect(engine.isCurrent(result.valueOrNull!, version), isTrue);
    expect(engine.isCurrent(result.valueOrNull!, 'new-version'), isFalse);
  });

  test(
    'prefers a book matching both chosen needs over an earlier partial match',
    () {
      final partial = Book.fromJson(
        validBookJson()
          ..['restGoals'] = ['light_rest']
          ..['recommendationReasons'] = {
            'default': '합성 소개',
            'theme:tired_day': '테마 이유',
          },
      );
      final both = Book.fromJson(validBookJson(id: otherId)..['isbn'] = null);
      final result = engine.recommend(
        books: [partial, both],
        catalogVersion: version,
        theme: EmotionTheme.tiredDay,
        restGoal: RestGoal.comfort,
      );
      expect(result.valueOrNull?.book.id, both.id);
      expect(
        result.valueOrNull?.reason.text,
        both
            .reasonFor(theme: EmotionTheme.tiredDay, restGoal: RestGoal.comfort)
            .text,
      );
    },
  );

  test('fallback reason is not marked personalized', () {
    final result = engine.recommend(
      books: [Book.fromJson(secondBookJson())],
      catalogVersion: version,
      theme: EmotionTheme.freshStart,
      restGoal: null,
    );
    expect(result.valueOrNull?.reason.source, ReasonSource.fallback);
  });

  test('core fit outranks genre and genre breaks only core ties', () {
    final lowerFitGenre = Book.fromJson(
      validBookJson()
        ..['restGoals'] = ['light_rest']
        ..['genres'] = ['novel']
        ..['recommendationReasons'] = {
          'default': '합성 소개',
          'theme:tired_day': '테마 이유',
        },
    );
    final strongerFit = Book.fromJson(
      validBookJson(id: otherId)
        ..['genres'] = ['essay']
        ..['isbn'] = null,
    );
    final coreFirst = engine.recommend(
      books: [lowerFitGenre, strongerFit],
      catalogVersion: version,
      theme: EmotionTheme.tiredDay,
      restGoal: RestGoal.comfort,
      preferredGenre: 'novel',
    );
    expect(coreFirst.valueOrNull?.book.id, strongerFit.id);

    final tiedGenre = Book.fromJson(
      validBookJson(id: otherId)
        ..['genres'] = ['novel']
        ..['isbn'] = null,
    );
    final tied = engine.recommend(
      books: [strongerFit, tiedGenre],
      catalogVersion: version,
      theme: EmotionTheme.tiredDay,
      restGoal: RestGoal.comfort,
      preferredGenre: 'novel',
    );
    expect(tied.valueOrNull?.book.id, tiedGenre.id);
    expect(
      engine
          .recommend(
            books: [strongerFit, tiedGenre],
            catalogVersion: version,
            theme: EmotionTheme.tiredDay,
            restGoal: RestGoal.comfort,
          )
          .valueOrNull
          ?.book
          .id,
      strongerFit.id,
    );
    expect(
      engine
          .recommend(
            books: [strongerFit],
            catalogVersion: version,
            theme: EmotionTheme.tiredDay,
            restGoal: RestGoal.comfort,
            preferredGenre: 'novel',
          )
          .valueOrNull
          ?.book
          .id,
      strongerFit.id,
    );
  });

  test('genre preference survives exclusions without forcing a zero match', () {
    final essay = Book.fromJson(validBookJson());
    final novel = Book.fromJson(
      validBookJson(id: otherId)
        ..['genres'] = ['novel']
        ..['isbn'] = null,
    );
    final afterExclusion = engine.recommend(
      books: [essay, novel],
      catalogVersion: version,
      theme: EmotionTheme.tiredDay,
      restGoal: RestGoal.comfort,
      preferredGenre: 'novel',
      excludedBookIds: {novel.id},
    );
    expect(afterExclusion.valueOrNull?.book.id, essay.id);
  });

  test('essay and self-help break equal core-fit ties', () {
    for (final genre in ['essay', 'self_help']) {
      final other = Book.fromJson(validBookJson()..['genres'] = ['novel']);
      final preferred = Book.fromJson(
        validBookJson(id: otherId)
          ..['genres'] = [genre]
          ..['isbn'] = null,
      );
      final result = engine.recommend(
        books: [other, preferred],
        catalogVersion: version,
        theme: EmotionTheme.tiredDay,
        restGoal: RestGoal.comfort,
        preferredGenre: genre,
      );
      expect(result.valueOrNull?.book.id, preferred.id);
    }
  });

  test('excludes unreviewed, inactive, and excluded books', () {
    final draft = Book.fromJson(validBookJson()..['reviewStatus'] = 'draft');
    final inactive = Book.fromJson(
      validBookJson(id: otherId)..['isActive'] = false,
    );
    final live = Book.fromJson(
      validBookJson(id: '33333333-3333-4333-8333-333333333333')
        ..['isbn'] = null,
    );
    final result = engine.recommend(
      books: [draft, inactive, live],
      catalogVersion: version,
      theme: EmotionTheme.tiredDay,
      restGoal: null,
    );
    expect(result.valueOrNull?.book.id, live.id);
    final exhausted = engine.recommend(
      books: [draft, inactive, live],
      catalogVersion: version,
      theme: EmotionTheme.tiredDay,
      restGoal: null,
      excludedBookIds: {live.id},
    );
    expect(exhausted.isSuccess, isTrue);
    expect(exhausted.valueOrNull, isNull);
  });

  test('does not force a zero-match recommendation', () {
    final result = engine.recommend(
      books: [Book.fromJson(secondBookJson())],
      catalogVersion: version,
      theme: EmotionTheme.tiredDay,
      restGoal: RestGoal.comfort,
    );
    expect(result.isSuccess, isTrue);
    expect(result.valueOrNull, isNull);
  });

  test('rejects stale or invalid inputs', () {
    final book = Book.fromJson(validBookJson());
    expect(
      engine
          .recommend(
            books: [book],
            catalogVersion: 'stale',
            theme: EmotionTheme.tiredDay,
            restGoal: null,
          )
          .failureOrNull
          ?.code,
      DomainErrorCode.catalogMismatch,
    );
    expect(
      engine
          .recommend(
            books: [book],
            catalogVersion: version,
            theme: null,
            restGoal: null,
          )
          .failureOrNull
          ?.code,
      DomainErrorCode.invalidInput,
    );
  });
}
