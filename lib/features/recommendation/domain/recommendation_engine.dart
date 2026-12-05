import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/taxonomy.dart';
import '../../../shared/result/domain_failure.dart';
import '../../../shared/result/result.dart';

class RecommendationSelection {
  const RecommendationSelection(this.book, this.reason);

  final Book book;
  final BookReason reason;

  String get catalogVersion => book.catalogVersion;
}

/// 검수된 로컬 카탈로그에서 한 권을 고른다. 가중치는 도서 검수 후 합의한다.
class RecommendationEngine {
  const RecommendationEngine();

  /// 후보 소진·0점 후보는 성공(null), 버전 불일치는 실패로 구분한다.
  Result<RecommendationSelection?> recommend({
    required List<Book> books,
    required String catalogVersion,
    required EmotionTheme? theme,
    required RestGoal? restGoal,
    Set<String> excludedBookIds = const {},
  }) {
    if (catalogVersion.trim().isEmpty || (theme == null && restGoal == null)) {
      return Failure(DomainFailure.of(DomainErrorCode.invalidInput));
    }
    if (books.any((book) => book.catalogVersion != catalogVersion)) {
      return Failure(DomainFailure.of(DomainErrorCode.catalogMismatch));
    }
    RecommendationSelection? best;
    var bestMatches = 0;
    for (final book in books) {
      if (!book.isRecommendable || excludedBookIds.contains(book.id)) continue;
      final matches =
          (theme != null && book.themes.contains(theme) ? 1 : 0) +
          (restGoal != null && book.restGoals.contains(restGoal) ? 1 : 0);
      if (matches <= bestMatches) continue;
      bestMatches = matches;
      best = RecommendationSelection(
        book,
        book.reasonFor(theme: theme, restGoal: restGoal),
      );
      if (matches == 2) break;
    }
    return Success(best);
  }

  bool isCurrent(RecommendationSelection selection, String catalogVersion) =>
      selection.catalogVersion == catalogVersion;
}
