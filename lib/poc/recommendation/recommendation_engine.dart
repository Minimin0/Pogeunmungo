class PocBook {
  const PocBook({
    required this.id,
    required this.catalogVersion,
    required this.reviewed,
    required this.tags,
    required this.burden,
  });

  final String id;
  final String catalogVersion;
  final bool reviewed;
  final Set<String> tags;
  final int burden;
}

class PocRequest {
  const PocRequest({
    required this.catalogVersion,
    required this.currentTag,
    required this.purposeTag,
    required this.maxBurden,
    this.excludedIds = const {},
  });

  final String catalogVersion;
  final String currentTag;
  final String purposeTag;
  final int maxBurden;
  final Set<String> excludedIds;
}

class PocRecommendation {
  const PocRecommendation(this.book, this.score, this.reason);

  final PocBook book;
  final int score;
  final String reason;
}

class RecommendationEngine {
  const RecommendationEngine();

  PocRecommendation? recommend(List<PocBook> catalog, PocRequest request) {
    if (request.catalogVersion.trim().isEmpty ||
        request.currentTag.trim().isEmpty ||
        request.purposeTag.trim().isEmpty ||
        request.maxBurden < 0 ||
        request.maxBurden > 2) {
      throw ArgumentError('Invalid current recommendation input');
    }
    final ids = <String>{};
    for (final book in catalog) {
      if (book.id.trim().isEmpty ||
          book.catalogVersion.trim().isEmpty ||
          book.burden < 0 ||
          book.burden > 2 ||
          !ids.add(book.id)) {
        throw ArgumentError('Invalid or duplicate catalog book');
      }
    }

    PocRecommendation? best;
    for (final book in catalog) {
      if (!book.reviewed ||
          book.catalogVersion != request.catalogVersion ||
          book.burden > request.maxBurden ||
          request.excludedIds.contains(book.id)) {
        continue;
      }
      final current = book.tags.contains(request.currentTag);
      final purpose = book.tags.contains(request.purposeTag);
      if (!current && !purpose) {
        continue;
      }
      final score = (current ? 3 : 0) + (purpose ? 2 : 0);
      final reason =
          '${[if (current) '현재 선택한 상태', if (purpose) '원하는 휴식 방향'].join('와 ')}에 맞는 테스트 도서입니다.';
      final candidate = PocRecommendation(book, score, reason);
      if (best == null ||
          score > best.score ||
          (score == best.score && book.id.compareTo(best.book.id) < 0)) {
        best = candidate;
      }
    }
    return best;
  }
}
