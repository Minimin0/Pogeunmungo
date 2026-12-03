import 'package:flutter/foundation.dart';

import '../../../shared/catalog/book.dart';
import '../../../shared/result/domain_failure.dart';
import '../../../shared/result/result.dart';
import '../../bookshelf/domain/bookshelf_item.dart';
import '../../bookshelf/domain/bookshelf_repository.dart';
import '../../catalog/domain/catalog_repository.dart';

enum BookCardStatus { loading, ready, error }

/// 책 카드(앞면·뒷면) 화면의 상태.
///
/// - 도서 데이터가 아니라 **ID**로 시작한다(`BookCardArgs`와 같은 규칙). 카탈로그에서
///   조회하며 비활성 도서도 열람할 수 있다.
/// - **추천 이유는 받은 문구만** 보여 준다. 직접 탐색으로 열면 이유가 없다. 기본
///   이유는 [reasonIsPersonalized]가 false이므로 맞춤처럼 표시하면 안 된다.
/// - 책장 보관은 사용자가 직접 누를 때만 한다. 새로 보관할 수 있는 책은 신규 추천
///   대상(검수·활성)뿐이다. 이미 보관한 책은 비활성이어도 빼기만 가능하다.
/// - 저장 중 중복 요청은 저장소를 한 번만 부른다. 계정이 바뀌면 [refreshSaved]를
///   호출하며, 그 전에 시작한 늦은 응답은 버린다.
class BookCardViewModel extends ChangeNotifier {
  /// [bookId]나 [reasonText]가 비었거나, 이유 없이 [reasonIsPersonalized]가
  /// 참이면 [ArgumentError].
  BookCardViewModel({
    required this._catalog,
    required this._shelf,
    required this.bookId,
    this.catalogVersion,
    this.reasonText,
    this.reasonIsPersonalized = false,
  }) {
    if (bookId.trim().isEmpty) {
      throw ArgumentError.value(bookId, 'bookId', '비어 있을 수 없습니다');
    }
    final reason = reasonText;
    if (reason != null && reason.trim().isEmpty) {
      throw ArgumentError.value(reason, 'reasonText', '비어 있을 수 없습니다');
    }
    if (reasonIsPersonalized && reason == null) {
      throw ArgumentError.value(
        reasonIsPersonalized,
        'reasonIsPersonalized',
        '이유 문구 없이 맞춤 이유일 수 없습니다',
      );
    }
  }

  final CatalogRepository _catalog;
  final BookshelfRepository _shelf;

  final String bookId;
  final String? catalogVersion;
  final String? reasonText;
  final bool reasonIsPersonalized;

  BookCardStatus _status = BookCardStatus.loading;
  DomainFailure? _failure;
  Book? _book;
  bool _isSaved = false;
  bool _isSavedKnown = false;
  bool _isBackSide = false;
  bool _isBusy = false;
  bool _savedNotice = false;
  int _loadGeneration = 0;
  int _shelfGeneration = 0;
  bool _disposed = false;

  BookCardStatus get status => _status;

  /// [status]가 [BookCardStatus.error]일 때의 원인.
  DomainFailure? get failure => _failure;

  Book? get book => _book;

  /// 보여 줄 추천 이유. 직접 탐색으로 열었으면 null.
  String? get reason => reasonText;

  bool get hasReason => reasonText != null;

  bool get isBackSide => _isBackSide;

  bool get isSaved => _isSaved;

  /// 책장을 읽어 보관 여부를 확인했는지. 못 읽었으면 false이며 [isSaved]는 false로 둔다.
  bool get isSavedKnown => _isSavedKnown;

  /// 보관·빼기 요청을 처리하는 중.
  bool get isBusy => _isBusy;

  /// 방금 보관에 성공했다는 알림(저장 완료 표시용). [dismissSavedNotice]로 끈다.
  bool get savedNotice => _savedNotice;

  bool get _ready => _status == BookCardStatus.ready && _book != null;

  /// 새로 보관할 수 있는 상태인지.
  bool get canSave => _ready && _book!.isRecommendable && !_isSaved && !_isBusy;

  /// 책장에서 뺄 수 있는 상태인지.
  bool get canRemove => _ready && _isSaved && !_isBusy;

  /// 처음 읽거나 오류 뒤 다시 시도할 때 호출한다. 보던 면은 유지한다.
  Future<void> load() async {
    if (_disposed) return;
    final loadGen = ++_loadGeneration;
    final shelfGen = ++_shelfGeneration;
    _status = BookCardStatus.loading;
    _notify();

    final found = await _catalog.getById(bookId);
    final listed = await _shelf.list();
    if (_isLoadStale(loadGen)) return;

    final book = found.valueOrNull;
    if (book == null) {
      _book = null;
      _failure = found.failureOrNull;
      _status = BookCardStatus.error;
      _notify();
      return;
    }
    if (catalogVersion != null) {
      final version = await _catalog.catalogVersion();
      if (_isLoadStale(loadGen)) return;
      if (version.valueOrNull != catalogVersion ||
          book.catalogVersion != catalogVersion) {
        _book = null;
        _failure =
            version.failureOrNull ??
            DomainFailure.of(DomainErrorCode.catalogMismatch);
        _status = BookCardStatus.error;
        _notify();
        return;
      }
    }
    _book = book;
    _failure = null;
    if (shelfGen == _shelfGeneration) _applyShelf(listed);
    _status = BookCardStatus.ready;
    _notify();
  }

  /// 앞면과 뒷면을 바꾼다. 책을 불러오기 전에는 무시한다.
  void flip() {
    if (_disposed || !_ready) return;
    _isBackSide = !_isBackSide;
    _notify();
  }

  /// 계정이 바뀌었을 때 호출한다. 책장을 다시 읽고 늦은 이전 응답은 버린다.
  Future<void> refreshSaved() async {
    if (_disposed) return;
    final gen = ++_shelfGeneration;
    final listed = await _shelf.list();
    if (_disposed || gen != _shelfGeneration) return;
    _applyShelf(listed);
    _notify();
  }

  /// 현재 카탈로그 버전으로 책장에 보관한다.
  ///
  /// 보관할 수 없는 상태이거나 이미 처리 중이면 저장소를 부르지 않고 실패한다.
  /// 이미 보관된 책(`conflict`)이면 [isSaved]를 참으로 정리하고 알림은 켜지 않는다.
  Future<Result<BookshelfItem>> save() async {
    if (_disposed) return _fail(DomainErrorCode.unknown);
    if (_isBusy) return _fail(DomainErrorCode.conflict);
    if (!canSave) return _fail(DomainErrorCode.invalidInput);

    _isBusy = true;
    _notify();
    try {
      final version = await _catalog.catalogVersion();
      final current = version.valueOrNull;
      if (current == null) return Failure(version.failureOrNull!);
      final result = await _shelf.save(bookId: bookId, catalogVersion: current);
      if (_disposed) return result;
      if (result.isSuccess) {
        _isSaved = true;
        _isSavedKnown = true;
        _savedNotice = true;
      } else if (result.failureOrNull?.code == DomainErrorCode.conflict) {
        _isSaved = true;
        _isSavedKnown = true;
      }
      return result;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  /// 책장에서 뺀다. 성공하면 [isSaved]가 꺼진다.
  Future<Result<void>> remove() async {
    if (_disposed) return _fail(DomainErrorCode.unknown);
    if (_isBusy) return _fail(DomainErrorCode.conflict);
    if (!_ready) return _fail(DomainErrorCode.invalidInput);

    _isBusy = true;
    _notify();
    try {
      final result = await _shelf.remove(bookId);
      if (_disposed) return result;
      if (result.isSuccess) {
        _isSaved = false;
        _savedNotice = false;
      }
      return result;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  void dismissSavedNotice() {
    if (_disposed || !_savedNotice) return;
    _savedNotice = false;
    _notify();
  }

  void _applyShelf(Result<List<BookshelfItem>> listed) {
    final items = listed.valueOrNull;
    if (items == null) {
      _isSaved = false;
      _isSavedKnown = false;
      return;
    }
    _isSaved = items.any((item) => item.bookId == bookId);
    _isSavedKnown = true;
  }

  Failure<T> _fail<T>(DomainErrorCode code) => Failure(DomainFailure.of(code));

  bool _isLoadStale(int generation) =>
      _disposed || generation != _loadGeneration;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// 여러 번 호출해도 안전하다(소유자가 방어적으로 한 번 더 해제하는 경우).
  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }
}
