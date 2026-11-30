/// `effects` 채널의 효과음 ID(명세 F09). 언어·파일명에 의존하지 않는 안정 ID다.
///
/// 사서 발화음(`voice` 채널), 음악, 자연음은 [SfxPlayer]가 아니라 오디오
/// 컨트롤러를 거친다. ID를 바꾸면 호출하는 모든 화면이 영향을 받는다.
enum SfxId {
  /// 서점 입장: 문에 달린 작은 종소리
  doorBell,

  /// 아바타 이동: 나무 바닥 위 발걸음
  footstep,

  /// 도서 추천: 책을 책상 위에 내려놓는 소리
  bookPlace,

  /// 카드 등장: 종이와 책 표지의 마찰음
  cardAppear,

  /// 카드 전환: 책장 넘기는 소리
  pageTurn,

  /// 책장 보관: 책을 서가에 꽂는 소리
  shelveBook,

  /// LP 재생: 턴테이블 바늘과 음악 시작음
  lpStart,

  /// 서점 퇴장: 조용히 문을 닫는 소리
  doorClose,
}
