import '../shared/space/interaction_id.dart';

class AppRoutes {
  static const space = '/';
  static const auth = '/auth';
  static const librarian = '/librarian';
  static const recommendation = '/recommendation';
  static const bookshelf = '/bookshelf';
  static const rest = '/rest';

  /// 서점 입장 화면.
  static const entrance = '/entrance';

  /// 직접 도서 검색.
  static const bookSearch = '/book-search';

  /// 감정 서가의 테마별 탐색.
  static const emotionShelf = '/emotion-shelf';

  /// 추천받은 책을 확인하는 열람 책상.
  static const readingDesk = '/reading-desk';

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
    InteractionId.exit => entrance,
  };
}
