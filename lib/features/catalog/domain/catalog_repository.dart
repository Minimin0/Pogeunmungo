import '../../../shared/catalog/book.dart';
import '../../../shared/result/result.dart';

/// 검수 카탈로그 조회 계약. 게스트·오프라인에서도 동작해야 하므로 구현은
/// 로컬 JSON(`CatalogEnvelope`)이 원본이다.
///
/// 시그니처는 두 담당자 승인 전의 제안이며, 구현은 후속 PR에서 추가한다.
abstract interface class CatalogRepository {
  /// 카탈로그 파일 전체의 버전.
  Future<Result<String>> catalogVersion();

  /// 신규 추천·검색·감정 서가에 공개 가능한 reviewed && active 도서만.
  /// 구현은 UI에 필터링을 맡기지 않고 공개 카탈로그를 검사해야 한다.
  Future<Result<List<Book>>> list();

  /// [id]의 도서. 없으면 `invalidInput`과 `MessageKeys.bookNotFound`로 실패한다.
  /// draft/rejected는 반환하지 않는다. 일반적인 추천 종료로 비활성화된
  /// reviewed 도서는 기존 책장 상세에서만 제한적으로 열람할 수 있다.
  /// 권리·안전 철회 도서는 공개 카탈로그에서 제거해야 한다.
  Future<Result<Book>> getById(String id);
}
