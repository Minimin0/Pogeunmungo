/// 도서 분류 어휘. slug는 JSON·DB `text[]`·추천 입력이 공유하는 안정 ID이고,
/// 한글 표시명은 UI용으로만 쓴다. slug는 한 번 정하면 바꾸지 않는다.
library;

/// 감정 테마(명세 F04의 5개).
enum EmotionTheme {
  tiredDay('tired_day', '지친 하루 끝에'),
  anxiousNight('anxious_night', '불안한 밤에'),
  hardRelationships('hard_relationships', '관계가 힘들 때'),
  selfDoubt('self_doubt', '나를 미워하게 될 때'),
  freshStart('fresh_start', '다시 시작하고 싶을 때');

  const EmotionTheme(this.slug, this.label);

  final String slug;
  final String label;

  static EmotionTheme? fromSlug(String slug) {
    for (final value in values) {
      if (value.slug == slug) return value;
    }
    return null;
  }
}

/// 휴식 목적(명세 F04의 5개). 감정 테마와 일대일 대응이 아니다.
enum RestGoal {
  comfort('comfort', '공감과 위로'),
  clearMind('clear_mind', '복잡한 생각 정리'),
  escapeStory('escape_story', '다른 이야기에 몰입'),
  courage('courage', '새로운 용기와 동기'),
  lightRest('light_rest', '부담 없이 가볍게 쉬기');

  const RestGoal(this.slug, this.label);

  final String slug;
  final String label;

  static RestGoal? fromSlug(String slug) {
    for (final value in values) {
      if (value.slug == slug) return value;
    }
    return null;
  }
}

/// 장르 slug → 표시명. 명세에 목록이 없어 **임시 목록**이며 팀 합의 후 확정한다.
/// 데이터로 늘어날 수 있어 enum이 아닌 허용 목록으로 둔다.
const Map<String, String> genreLabels = {
  'essay': '에세이',
  'novel': '소설',
  'poetry': '시',
  'self_help': '자기계발',
  'humanities': '인문',
};

bool isKnownGenre(String slug) => genreLabels.containsKey(slug);

/// 읽기 부담 수준.
enum ReadingBurden {
  light,
  medium,
  heavy;

  static ReadingBurden? fromSlug(String slug) {
    for (final value in values) {
      if (value.name == slug) return value;
    }
    return null;
  }
}

/// 도서 검수 상태. 추천은 `reviewed`이면서 활성인 도서만 대상으로 한다.
enum ReviewStatus {
  draft,
  reviewed,
  rejected;

  static ReviewStatus? fromSlug(String slug) {
    for (final value in values) {
      if (value.name == slug) return value;
    }
    return null;
  }
}
