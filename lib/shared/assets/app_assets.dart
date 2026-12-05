/// 앱이 쓰는 이미지 에셋 경로. 출처와 상태는 `docs/engineering/ASSETS.md`에 있다.
///
/// 실제로 화면에서 쓰는 파일만 등록한다. 새 에셋은 `pubspec.yaml`의 폴더 등록과
/// 이 목록, 문서를 같은 변경에서 함께 고친다(`test/shared/app_assets_test.dart`가
/// 파일 존재와 폴더 등록을 확인한다).
class AppAssets {
  const AppAssets._();

  static const readingCornerBackground =
      'assets/images/space/backgrounds/reading_corner.png';

  /// 서점 메인(B01) 배경. 가구가 없는 빈 서점이다.
  static const shopBackground =
      'assets/images/space/backgrounds/shop_empty.png';

  /// 방문객(내 캐릭터) 대기 자세. 방향별 프레임이 없어 모든 방향에 쓴다.
  static const visitorIdleUp =
      'assets/images/characters/animation/frames/visitor/idle_up/00.png';

  /// 서점 카운터 위 소품(B01). 위치는 디자인 `LAYER_LAYOUT_V2.json`의 B01 레이어를 따른다.
  static const shopLamp = 'assets/images/space/shop/banker_lamp.png';
  static const shopBell = 'assets/images/space/shop/bell.png';
  static const shopPlant = 'assets/images/space/shop/plant_small.png';
  static const shopBookStack = 'assets/images/space/shop/book_stack_2.png';

  /// 열람 책상(D05)의 펼친 책 장식. 책 내용을 담지 않은 독립 에셋이다.
  static const readingOpenBook = 'assets/images/space/reading/open_book.png';

  static const mongleNeutral =
      'assets/images/characters/animation/frames/mongle/expression_neutral/00.png';

  static const mongleSad =
      'assets/images/characters/animation/frames/mongle/expression_sad/00.png';

  /// 표지 이미지가 없는 도서(D09)에 쓰는 대체 표지 7종. 책 내용과 무관한 장식이다.
  static const substituteCovers = <String>[
    'assets/images/books/cover_01.png',
    'assets/images/books/cover_02.png',
    'assets/images/books/cover_03.png',
    'assets/images/books/cover_04.png',
    'assets/images/books/cover_05.png',
    'assets/images/books/cover_06.png',
    'assets/images/books/cover_07.png',
  ];

  /// 도서 ID로 대체 표지를 고른다. 같은 ID는 언제나 같은 표지를 받는다.
  static String substituteCoverFor(String bookId) {
    var sum = 0;
    for (final unit in bookId.codeUnits) {
      sum = (sum * 31 + unit) & 0x7fffffff;
    }
    return substituteCovers[sum % substituteCovers.length];
  }

  /// 등록 점검용 전체 목록.
  static const all = <String>[
    readingCornerBackground,
    readingOpenBook,
    shopBackground,
    visitorIdleUp,
    shopLamp,
    shopBell,
    shopPlant,
    shopBookStack,
    mongleNeutral,
    mongleSad,
    ...substituteCovers,
  ];
}
