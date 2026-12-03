import '../shared/catalog/book.dart';
import '../shared/catalog/taxonomy.dart';
import '../shared/catalog/validators.dart';
import '../shared/result/domain_failure.dart';
import '../shared/result/result.dart';

/// 책 카드로 전달하는 ID와 검수된 추천 이유. 도서 자체는 화면에서 다시 조회한다.
class BookCardArgs {
  /// 직접 탐색에는 추천 이유가 없다.
  factory BookCardArgs({required String bookId}) {
    if (!isCanonicalUuid(bookId)) {
      throw ArgumentError.value(bookId, 'bookId', '정규 UUID여야 합니다');
    }
    return BookCardArgs._(bookId, null, null);
  }

  /// 추천 이유는 선택된 도서에서만 계산한다. 임의 문구/개인화 boolean을 받지
  /// 않으며 현재 카탈로그와 다른 도서는 복구 가능한 실패로 돌려준다.
  static Result<BookCardArgs> forRecommendation({
    required Book book,
    required String currentCatalogVersion,
    EmotionTheme? theme,
    RestGoal? restGoal,
  }) {
    if (!book.isRecommendable || book.catalogVersion != currentCatalogVersion) {
      return Failure(DomainFailure.of(DomainErrorCode.catalogMismatch));
    }
    return Success(
      BookCardArgs._(
        book.id,
        book.catalogVersion,
        book.reasonFor(theme: theme, restGoal: restGoal),
      ),
    );
  }

  const BookCardArgs._(this.bookId, this.catalogVersion, this.reason);

  final String bookId;

  /// 직접 탐색에서는 null. 추천 카드는 표시 직전에도 현재 버전과 대조한다.
  final String? catalogVersion;
  final BookReason? reason;

  String? get reasonText => reason?.text;

  bool get reasonIsPersonalized =>
      reason?.source == ReasonSource.theme ||
      reason?.source == ReasonSource.restGoal;

  bool isCurrentCatalogVersion(String currentVersion) =>
      catalogVersion == null || catalogVersion == currentVersion;

  @override
  bool operator ==(Object other) =>
      other is BookCardArgs &&
      other.bookId == bookId &&
      other.catalogVersion == catalogVersion &&
      other.reasonText == reasonText &&
      other.reason?.source == reason?.source;

  @override
  int get hashCode =>
      Object.hash(bookId, catalogVersion, reasonText, reason?.source);
}
