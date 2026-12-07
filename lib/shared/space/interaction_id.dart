/// 서점 공간의 접근 영역 ID. 언어에 의존하지 않는 안정 ID이며, 공간이 영역
/// 진입을 알리고 하단 직접 메뉴가 같은 기능에 접근할 때 함께 쓴다.
///
/// [id] 값은 저장·로그에 남을 수 있으므로 바꾸지 않는다. 새 영역은 추가만 한다.
enum InteractionId {
  /// 사서 카운터: 몽글 사서와 대화
  librarianCounter('librarianCounter'),

  /// 감정 서가: 테마별 도서 탐색
  emotionShelf('emotionShelf'),

  /// 열람 책상: 추천받은 책 카드 확인
  readingDesk('readingDesk'),

  /// 나만의 책장
  myBookshelf('myBookshelf'),

  /// 나만의 방: 음악·자연음 휴식
  myRoom('myRoom'),

  /// 함께 듣는 방: 모두가 같은 음악을 듣는 공용 방(B10, 왼쪽 아래)
  togetherRoom('togetherRoom'),

  /// 서점 퇴장
  exit('exit');

  const InteractionId(this.id);

  final String id;

  static InteractionId? fromId(String id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return null;
  }
}
