/// 합성 도서 JSON 생성 도우미. 실제 도서가 아니며 테스트 전용이다.
Map<String, Object?> validBookJson({
  String id = '11111111-1111-4111-8111-111111111111',
  String catalogVersion = '2026.11.30-test',
}) => {
  'id': id,
  'title': '테스트 도서 A',
  'author': '테스트 저자',
  'publisher': '테스트 출판사',
  'publishedOn': '2026-11-30',
  'isbn': '978-0-306-40615-7',
  'catalogVersion': catalogVersion,
  'reviewStatus': 'reviewed',
  'isActive': true,
  'themes': ['tired_day', 'anxious_night'],
  'restGoals': ['comfort', 'clear_mind'],
  'genres': ['essay'],
  'keywords': ['위로', '휴식'],
  'readingBurden': 'light',
  'summary': '합성 테스트용 소개문입니다.',
  'recommendationReasons': {
    'default': '가볍게 펼쳐 보기 좋은 책이에요.',
    'theme:tired_day': '지친 하루 끝에 천천히 읽기 좋아요.',
    'goal:comfort': '위로가 필요할 때 곁에 두기 좋아요.',
  },
  'coverAsset': null,
};

/// [id]가 다른 두 번째 합성 도서.
Map<String, Object?> secondBookJson({
  String catalogVersion = '2026.11.30-test',
}) =>
    validBookJson(
      id: '22222222-2222-4222-8222-222222222222',
      catalogVersion: catalogVersion,
    )..addAll({
      'title': '테스트 도서 B',
      'isbn': null,
      'themes': ['fresh_start'],
      'restGoals': ['light_rest'],
      'recommendationReasons': {'default': '부담 없이 읽기 좋은 책이에요.'},
    });
