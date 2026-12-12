import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';

void main() {
  group('EmotionTheme', () {
    test('has the five themes of the product spec with stable slugs', () {
      expect(EmotionTheme.values.map((t) => t.slug), [
        'tired_day',
        'anxious_night',
        'hard_relationships',
        'self_doubt',
        'fresh_start',
      ]);
    });

    test('keeps the Korean display names separate from slugs', () {
      expect(EmotionTheme.tiredDay.label, '지친 하루 끝에');
      expect(EmotionTheme.anxiousNight.label, '불안한 밤에');
      expect(EmotionTheme.hardRelationships.label, '관계가 힘들 때');
      expect(EmotionTheme.selfDoubt.label, '나를 미워하게 될 때');
      expect(EmotionTheme.freshStart.label, '다시 시작하고 싶을 때');
    });

    test('fromSlug resolves known slugs and rejects others', () {
      expect(EmotionTheme.fromSlug('self_doubt'), EmotionTheme.selfDoubt);
      expect(EmotionTheme.fromSlug('selfDoubt'), isNull);
      expect(EmotionTheme.fromSlug('나를 미워하게 될 때'), isNull);
      expect(EmotionTheme.fromSlug(''), isNull);
    });
  });

  group('RestGoal', () {
    test('has the five rest goals of the product spec with stable slugs', () {
      expect(RestGoal.values.map((g) => g.slug), [
        'comfort',
        'clear_mind',
        'escape_story',
        'courage',
        'light_rest',
      ]);
    });

    test('keeps the Korean display names separate from slugs', () {
      expect(RestGoal.comfort.label, '공감과 위로');
      expect(RestGoal.clearMind.label, '복잡한 생각 정리');
      expect(RestGoal.escapeStory.label, '다른 이야기에 몰입');
      expect(RestGoal.courage.label, '새로운 용기와 동기');
      expect(RestGoal.lightRest.label, '부담 없이 가볍게 쉬기');
    });

    test('fromSlug resolves known slugs and rejects others', () {
      expect(RestGoal.fromSlug('clear_mind'), RestGoal.clearMind);
      expect(RestGoal.fromSlug('clearMind'), isNull);
      expect(RestGoal.fromSlug(' comfort'), isNull);
    });
  });

  group('genres', () {
    test('lists the provisional genre slugs with labels', () {
      expect(genreLabels.keys, [
        'essay',
        'novel',
        'poetry',
        'self_help',
        'humanities',
      ]);
      expect(genreLabels['essay'], '에세이');
    });

    test('isKnownGenre accepts only listed slugs', () {
      expect(isKnownGenre('poetry'), isTrue);
      expect(isKnownGenre('Poetry'), isFalse);
      expect(isKnownGenre('sf'), isFalse);
    });
  });

  group('ReadingBurden', () {
    test('parses light, medium and heavy only', () {
      expect(ReadingBurden.fromSlug('light'), ReadingBurden.light);
      expect(ReadingBurden.fromSlug('medium'), ReadingBurden.medium);
      expect(ReadingBurden.fromSlug('heavy'), ReadingBurden.heavy);
      expect(ReadingBurden.fromSlug('0'), isNull);
      expect(ReadingBurden.fromSlug('Light'), isNull);
    });
  });

  group('ReviewStatus', () {
    test('parses draft, reviewed and rejected only', () {
      expect(ReviewStatus.fromSlug('draft'), ReviewStatus.draft);
      expect(ReviewStatus.fromSlug('reviewed'), ReviewStatus.reviewed);
      expect(ReviewStatus.fromSlug('rejected'), ReviewStatus.rejected);
      expect(ReviewStatus.fromSlug('approved'), isNull);
    });
  });
}
