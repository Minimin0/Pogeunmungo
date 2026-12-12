import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/catalog_format_exception.dart';
import '../../../shared/catalog/taxonomy.dart';
import '../../../shared/messages/messages_ko.dart';
import '../../../shared/result/domain_failure.dart';
import '../../../shared/result/result.dart';
import '../domain/catalog_repository.dart';
import 'catalog_envelope.dart';

/// 카탈로그 JSON 문자열을 돌려주는 함수. 앱에서는 번들 에셋을 읽고, 테스트에서는
/// 합성 문자열을 돌려준다. 앱은 초안 카탈로그(`assets/data/books.reviewed.json`)를 읽으며
/// 초안 도서는 검수 전이라 `isRecommendable`이 아니어서 탐색 목록에 나오지 않는다.
typedef CatalogLoader = Future<String> Function();

/// 로컬 JSON이 원본인 [CatalogRepository]. 게스트·오프라인에서도 동작한다.
///
/// - 처음 요청될 때 한 번 읽어 메모리에 보관한다. 동시에 들어온 요청은 한 번의
///   읽기를 공유한다.
/// - **실패는 보관하지 않는다.** 다음 호출이 다시 읽기를 시도한다.
/// - 읽기 오류는 재시도 가능한 `storageFailure`, 카탈로그 데이터 오류는 재시도해도
///   같으므로 `unknown`(재시도 불가)이다. 실패에는 경로·원문 같은 상세를 담지 않는다.
/// - [list]는 공개 대상만 반환한다. [getById]는 기존 책장의 일반 비활성
///   reviewed 도서도 열람할 수 있지만 미검수 도서는 반환하지 않는다.
class LocalCatalogRepository implements CatalogRepository {
  LocalCatalogRepository({required this._loader});

  final CatalogLoader _loader;
  CatalogEnvelope? _catalog;
  Future<Result<CatalogEnvelope>>? _inFlight;

  @override
  Future<Result<String>> catalogVersion() async => (await _load()).when(
    success: (catalog) => Success(catalog.catalogVersion),
    failure: Failure.new,
  );

  @override
  Future<Result<List<Book>>> list() async => (await _load()).when(
    success: (catalog) => Success(
      List.unmodifiable(catalog.books.where((book) => book.isRecommendable)),
    ),
    failure: Failure.new,
  );

  @override
  Future<Result<Book>> getById(String id) async => (await _load()).when(
    success: (catalog) {
      final book = catalog.byId(id);
      if (book == null || book.reviewStatus != ReviewStatus.reviewed) {
        return Failure(
          DomainFailure.of(
            DomainErrorCode.invalidInput,
            messageKey: MessageKeys.bookNotFound,
          ),
        );
      }
      return Success(book);
    },
    failure: Failure.new,
  );

  Future<Result<CatalogEnvelope>> _load() {
    final cached = _catalog;
    if (cached != null) return Future.value(Success(cached));
    final running = _inFlight;
    if (running != null) return running;

    final attempt = _loadOnce();
    _inFlight = attempt;
    // 완료된 뒤에 비운다. 로더가 동기적으로 던져도 위 대입 이후에 실행되므로
    // 실패한 시도가 계속 남아 재시도를 막지 않는다.
    attempt.whenComplete(() {
      if (identical(_inFlight, attempt)) _inFlight = null;
    });
    return attempt;
  }

  Future<Result<CatalogEnvelope>> _loadOnce() async {
    try {
      final text = await _loader();
      final catalog = CatalogEnvelope.fromJsonString(text);
      _catalog = catalog;
      return Success(catalog);
    } on CatalogFormatException {
      return Failure(DomainFailure.of(DomainErrorCode.unknown));
    } catch (_) {
      return Failure(DomainFailure.of(DomainErrorCode.storageFailure));
    }
  }
}
