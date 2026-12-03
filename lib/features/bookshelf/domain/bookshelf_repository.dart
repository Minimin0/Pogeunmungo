import '../../../shared/result/result.dart';
import 'bookshelf_item.dart';

/// 개인 책장 계약. 게스트는 세션 메모리, 로그인 사용자는 서버에 보관한다.
///
/// 구현은 인증 상태 변경(로그아웃·계정 전환)을 구독해 캐시를 비우고 이전
/// 계정의 지연 응답을 버려야 한다. 시그니처는 승인 전 제안이며 구현은 후속
/// PR에서 추가한다.
abstract interface class BookshelfRepository {
  /// 보관한 책. 최근에 보관한 순서(`savedAt` 내림차순)이다.
  Future<Result<List<BookshelfItem>>> list();

  /// [bookId]를 보관한다. 서버 검증을 위해 현재 카탈로그 버전을 함께 보낸다.
  ///
  /// - 이미 보관한 책: `conflict`
  /// - 버전이 서버와 다름·공개 카탈로그에 없는 도서(미검수 포함): `catalogMismatch`
  /// - 조회 가능한 일반 비활성 도서: 신규 저장 불가(`invalidInput`)
  /// - 오프라인에서 서버 저장: `networkUnavailable`
  Future<Result<BookshelfItem>> save({
    required String bookId,
    required String catalogVersion,
  });

  /// [bookId] 보관을 해제한다. 도서와 추천 이력은 그대로 두며, 보관하지 않은
  /// 책도 성공으로 처리한다(멱등).
  Future<Result<void>> remove(String bookId);

  /// 인증 구독 등 자원을 해제한다.
  void dispose();
}
