import '../../../shared/catalog/book.dart';
import '../../../shared/result/result.dart';

/// 검수 카탈로그 조회 계약. 게스트·오프라인에서도 동작해야 하므로 구현은
/// 로컬 JSON(`CatalogEnvelope`)이 원본이다.
///
/// 시그니처는 두 담당자 승인 전의 제안이며, 구현은 후속 PR에서 추가한다.
abstract interface class CatalogRepository {
  /// 카탈로그 파일 전체의 버전.
  Future<Result<String>> catalogVersion();

  /// 모든 도서. 비활성·미검수 도서도 포함하므로 추천 후보는
  /// [Book.isRecommendable]로 걸러야 한다.
  Future<Result<List<Book>>> list();

  /// [id]의 도서. 없으면 `invalidInput`과 `MessageKeys.bookNotFound`로 실패한다.
  /// 비활성 도서도 반환한다(기존 책장 열람용).
  Future<Result<Book>> getById(String id);
}
