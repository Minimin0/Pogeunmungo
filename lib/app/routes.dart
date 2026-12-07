import '../shared/space/interaction_id.dart';

class AppRoutes {
  static const space = '/';
  static const auth = '/auth';
  static const librarian = '/librarian';
  static const recommendation = '/recommendation';
  static const bookshelf = '/bookshelf';
  static const rest = '/rest';

  /// 함께 듣는 방(G01~G05, P2 가짜 데이터).
  static const togetherRoom = '/together-room';

  /// 서점 입장 화면.
  static const entrance = '/entrance';

  /// 직접 도서 검색.
  static const bookSearch = '/book-search';

  /// 감정 서가의 테마별 탐색.
  static const emotionShelf = '/emotion-shelf';

  /// 추천받은 책을 확인하는 열람 책상.
  static const readingDesk = '/reading-desk';

  /// 설정(K01) 진입. K02~K13은 기능별 화면 또는 같은 화면의 상태로 구현하며
  /// 상태마다 전역 route를 추가하지 않는다. 실제 기능은 Domain A가 구현한다.
  static const settings = '/settings';

  /// 책 카드. `BookCardArgs`를 인자로 받는다.
  static const bookCard = '/book-card';

  /// 접근 영역에서 열리는 화면. 퇴장은 입장 화면으로 돌아간다(이동 방식은 공간
  /// 화면이 정한다).
  static String routeFor(InteractionId interaction) => switch (interaction) {
    InteractionId.librarianCounter => librarian,
    InteractionId.emotionShelf => emotionShelf,
    InteractionId.readingDesk => readingDesk,
    InteractionId.myBookshelf => bookshelf,
    InteractionId.myRoom => rest,
    InteractionId.togetherRoom => togetherRoom,
    InteractionId.exit => entrance,
  };
}
