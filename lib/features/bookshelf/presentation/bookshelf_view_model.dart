import 'package:flutter/foundation.dart';

import '../../../shared/catalog/book.dart';
import '../../../shared/result/domain_failure.dart';
import '../../../shared/result/result.dart';
import '../../catalog/domain/catalog_repository.dart';
import '../domain/bookshelf_item.dart';
import '../domain/bookshelf_repository.dart';

enum BookshelfStatus { loading, ready, error }

/// 책장의 한 칸. 보관 항목과 카탈로그에서 찾은 도서 정보.
class BookshelfEntry {
  const BookshelfEntry({required this.item, required this.book});

  final BookshelfItem item;

  /// 카탈로그에 없으면 null. 이 경우에도 사용자가 책장에서 뺄 수 있어야 한다.
  final Book? book;

  /// 카탈로그에서 도서 정보를 찾았는지.
  bool get isAvailable => book != null;

  /// 더 이상 새로 추천되지 않는(비활성) 도서. 책장에는 그대로 남고 열람할 수 있다.
  bool get isRetired => book != null && !book!.isActive;
}

/// 개인 책장 화면의 상태.
///
/// - 항목은 [BookshelfRepository]에서, 도서 정보는 [CatalogRepository]에서 읽는다.
/// - 저장·삭제가 성공하면 조용히 다시 읽는다(로딩 표시 없음). 실패는 [Result]로
///   돌려주며 목록 상태는 바꾸지 않는다.
/// - 계정이 바뀌면 [onSessionChanged]를 호출한다. 이전 사용자의 항목을 즉시 비우고
///   다시 읽으며, **그 전에 시작한 늦은 응답은 버린다.**
class BookshelfViewModel extends ChangeNotifier {
  BookshelfViewModel({required this._shelf, required this._catalog});

  final BookshelfRepository _shelf;
  final CatalogRepository _catalog;

  BookshelfStatus _status = BookshelfStatus.loading;
  List<BookshelfEntry> _entries = const [];
  DomainFailure? _failure;
  int _generation = 0;
  bool _disposed = false;

  BookshelfStatus get status => _status;
  List<BookshelfEntry> get entries => _entries;

  /// [status]가 [BookshelfStatus.error]일 때의 원인.
  DomainFailure? get failure => _failure;

  /// 읽기를 마쳤고 보관한 책이 없을 때.
  bool get isEmpty => _status == BookshelfStatus.ready && _entries.isEmpty;

  bool contains(String bookId) =>
      _entries.any((entry) => entry.item.bookId == bookId);

  /// 처음 읽거나 오류 뒤 다시 시도할 때 호출한다. 로딩 상태를 보여 준다.
  Future<void> load() async {
    if (_disposed) return;
    final generation = ++_generation;
    _status = BookshelfStatus.loading;
    _notify();
    await _fetch(generation);
  }

  /// 계정이 바뀌었을 때 호출한다.
  Future<void> onSessionChanged() async {
    if (_disposed) return;
    final generation = ++_generation;
    _entries = const [];
    _failure = null;
    _status = BookshelfStatus.loading;
    _notify();
    await _fetch(generation);
  }

  /// [bookId]를 현재 카탈로그 버전으로 보관한다. 성공하면 목록을 다시 읽는다.
  Future<Result<BookshelfItem>> save(String bookId) async {
    if (_disposed) return _closed();
    final version = await _catalog.catalogVersion();
    final currentVersion = version.valueOrNull;
    if (currentVersion == null) return Failure(version.failureOrNull!);
    final result = await _shelf.save(
      bookId: bookId,
      catalogVersion: currentVersion,
    );
    if (result.isSuccess) await _refresh();
    return result;
  }

  /// [bookId]를 책장에서 뺀다. 성공하면 목록을 다시 읽는다.
  Future<Result<void>> remove(String bookId) async {
    if (_disposed) return _closed();
    final result = await _shelf.remove(bookId);
    if (result.isSuccess) await _refresh();
    return result;
  }

  Future<void> _refresh() async {
    final generation = ++_generation;
    await _fetch(generation);
  }

  Future<void> _fetch(int generation) async {
    final listed = await _shelf.list();
    if (_isStale(generation)) return;
    final items = listed.valueOrNull;
    if (items == null) {
      _failure = listed.failureOrNull;
      _status = BookshelfStatus.error;
      _notify();
      return;
    }
    final entries = await Future.wait([
      for (final item in items) _entryFor(item),
    ]);
    if (_isStale(generation)) return;
    _entries = List.unmodifiable(entries);
    _failure = null;
    _status = BookshelfStatus.ready;
    _notify();
  }

  Future<BookshelfEntry> _entryFor(BookshelfItem item) async {
    final book = (await _catalog.getById(item.bookId)).valueOrNull;
    return BookshelfEntry(item: item, book: book);
  }

  bool _isStale(int generation) => _disposed || generation != _generation;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Failure<T> _closed<T>() => Failure(DomainFailure.of(DomainErrorCode.unknown));

  /// 여러 번 호출해도 안전하다(소유자가 방어적으로 한 번 더 해제하는 경우).
  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }
}
