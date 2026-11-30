import '../../../shared/result/result.dart';
import 'external_book.dart';

/// 외부 서지 API로 도서를 검색하는 계약. 검수 카탈로그(`CatalogRepository`)와 별개다.
///
/// 네트워크가 필요하다. 실패는 [Result]의 `DomainFailure`로 돌려주고 예외를 던지지
/// 않는다. 결과를 저장하지 않는다.
abstract interface class ExternalBookSearchRepository {
  /// [query]로 검색한 [page]쪽(1부터)의 [size]건.
  Future<Result<ExternalBookPage>> search(
    String query, {
    int page = 1,
    int size = 10,
  });
}
