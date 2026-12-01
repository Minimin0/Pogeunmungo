/// `AppRoutes.bookCard`의 인자. 도서 데이터 자체가 아니라 ID만 넘기고, 화면이
/// 카탈로그에서 조회한다.
class BookCardArgs {
  /// [bookId]·[reasonText]가 비어 있거나 [reasonIsPersonalized]가 이유 없이
  /// 참이면 [ArgumentError].
  factory BookCardArgs({
    required String bookId,
    String? reasonText,
    bool reasonIsPersonalized = false,
  }) {
    if (bookId.trim().isEmpty) {
      throw ArgumentError.value(bookId, 'bookId', '비어 있을 수 없습니다');
    }
    if (reasonText != null && reasonText.trim().isEmpty) {
      throw ArgumentError.value(reasonText, 'reasonText', '비어 있을 수 없습니다');
    }
    if (reasonIsPersonalized && reasonText == null) {
      throw ArgumentError.value(
        reasonIsPersonalized,
        'reasonIsPersonalized',
        '이유 문구 없이 맞춤 이유일 수 없습니다',
      );
    }
    return BookCardArgs._(bookId, reasonText, reasonIsPersonalized);
  }

  const BookCardArgs._(this.bookId, this.reasonText, this.reasonIsPersonalized);

  /// 소문자 하이픈 UUID. 형식·존재 검증은 카탈로그 조회(`getById`)가 한다.
  final String bookId;

  /// 검수된 추천 이유. 직접 탐색으로 열면 null이다.
  final String? reasonText;

  /// 감정 테마·휴식 목적에 맞춘 이유일 때만 true. 기본(default) 이유나 이유가
  /// 없을 때는 false이며, 이때 UI는 이유를 개인 맞춤처럼 표시하면 안 된다.
  final bool reasonIsPersonalized;

  @override
  bool operator ==(Object other) =>
      other is BookCardArgs &&
      other.bookId == bookId &&
      other.reasonText == reasonText &&
      other.reasonIsPersonalized == reasonIsPersonalized;

  @override
  int get hashCode => Object.hash(bookId, reasonText, reasonIsPersonalized);
}
