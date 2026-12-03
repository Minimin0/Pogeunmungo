import 'dart:async';

import '../../../shared/catalog/validators.dart';
import '../../../shared/messages/messages_ko.dart';
import '../../../shared/result/domain_failure.dart';
import '../../../shared/result/result.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../domain/bookshelf_item.dart';
import '../domain/bookshelf_repository.dart';

/// 앱 세션 메모리에만 보관하는 [BookshelfRepository]. 앱을 종료하면 사라진다.
///
/// 게스트 책장의 구현이다. 서버(Supabase)와 연동한 로그인 사용자 책장은 제품 DB
/// 계약이 승인된 뒤 별도 구현으로 추가하며, 그 전까지 로그인 사용자의 항목도
/// 이 저장소가 메모리에만 보관한다(서버에 저장되지 않는다).
///
/// - **사용자가 바뀌면 보관 항목을 모두 비운다**(게스트 → 로그인, 계정 A → B, 로그아웃).
///   게스트 책장은 로그인 책장으로 자동 병합하지 않는다. 같은 사용자의 반복 이벤트는
///   무시한다. 정규 UUID가 아닌 사용자 ID는 이전 데이터를 남기지 않도록 비우고
///   게스트로 취급한다.
/// - **사용자가 바뀌기 전에 시작한 저장이 늦게 끝나면 버린다**(`forbidden`).
/// - 새로 보관할 수 있는 도서는 검수되고 활성인 도서뿐이다. 이미 보관한 항목이 나중에
///   비활성이 되어도 목록에 남는다(합의 B12).
/// - 오류: 중복은 `conflict`, 공개 카탈로그에 없는 도서·버전 불일치는 `catalogMismatch`,
///   형식이 틀린 ID와 조회 가능한 비활성 도서는 `invalidInput`, 카탈로그 읽기 실패는
///   그대로 전달한다.
class MemoryBookshelfRepository implements BookshelfRepository {
  /// [userChanges]는 인증 상태가 바뀔 때마다 사용자 ID(게스트는 null)를 내보낸다.
  /// `AuthSnapshot` 타입에 의존하지 않도록 ID 스트림으로 받는다.
  ///
  /// [initialUserId]가 정규 UUID가 아니면 [ArgumentError].
  MemoryBookshelfRepository({
    required this.catalog,
    required Stream<String?> userChanges,
    String? initialUserId,
    DateTime Function()? clock,
  }) : _userId = initialUserId,
       _clock = clock ?? (() => DateTime.now().toUtc()) {
    if (initialUserId != null && !isCanonicalUuid(initialUserId)) {
      throw ArgumentError.value(
        initialUserId,
        'initialUserId',
        '소문자 하이픈 UUID여야 합니다',
      );
    }
    _subscription = userChanges.listen(_onUserChanged, onError: (_) {});
  }

  final CatalogRepository catalog;
  final DateTime Function() _clock;
  late final StreamSubscription<String?> _subscription;

  String? _userId;
  final List<BookshelfItem> _items = [];
  int _generation = 0;
  bool _disposed = false;

  void _onUserChanged(String? id) {
    if (_disposed || id == _userId) return;
    _items.clear();
    _generation++;
    _userId = (id != null && isCanonicalUuid(id)) ? id : null;
  }

  @override
  Future<Result<List<BookshelfItem>>> list() async {
    if (_disposed) return _closed();
    // 최근 보관한 순서. 시각이 같으면 나중에 보관한 항목이 먼저다.
    final indexed = [
      for (var i = 0; i < _items.length; i++) (index: i, item: _items[i]),
    ];
    indexed.sort((a, b) {
      final byTime = b.item.savedAt.compareTo(a.item.savedAt);
      return byTime != 0 ? byTime : b.index.compareTo(a.index);
    });
    return Success(List.unmodifiable([for (final e in indexed) e.item]));
  }

  @override
  Future<Result<BookshelfItem>> save({
    required String bookId,
    required String catalogVersion,
  }) async {
    if (_disposed) return _closed();
    if (!isCanonicalUuid(bookId)) {
      return Failure(DomainFailure.of(DomainErrorCode.invalidInput));
    }
    final generation = _generation;

    final versionResult = await catalog.catalogVersion();
    final bookResult = await catalog.getById(bookId);

    if (_disposed) return _closed();
    if (generation != _generation) {
      return Failure(DomainFailure.of(DomainErrorCode.forbidden));
    }

    final currentVersion = versionResult.valueOrNull;
    if (currentVersion == null) return Failure(versionResult.failureOrNull!);
    final book = bookResult.valueOrNull;
    if (book == null) {
      final failure = bookResult.failureOrNull!;
      return Failure(
        failure.code == DomainErrorCode.invalidInput
            ? DomainFailure.of(DomainErrorCode.catalogMismatch)
            : failure,
      );
    }
    if (currentVersion != catalogVersion) {
      return Failure(DomainFailure.of(DomainErrorCode.catalogMismatch));
    }
    if (!book.isRecommendable) {
      return Failure(
        DomainFailure.of(
          DomainErrorCode.invalidInput,
          messageKey: MessageKeys.bookNotFound,
        ),
      );
    }
    if (_items.any((item) => item.bookId == bookId)) {
      return Failure(DomainFailure.of(DomainErrorCode.conflict));
    }

    final item = BookshelfItem(
      userId: _userId,
      bookId: bookId,
      savedAt: _clock().toUtc(),
    );
    _items.add(item);
    return Success(item);
  }

  @override
  Future<Result<void>> remove(String bookId) async {
    if (_disposed) return _closed();
    _items.removeWhere((item) => item.bookId == bookId);
    return const Success(null);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _items.clear();
    _subscription.cancel();
  }

  Failure<T> _closed<T>() => Failure(DomainFailure.of(DomainErrorCode.unknown));
}
