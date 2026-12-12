import 'package:flutter/foundation.dart';

import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/taxonomy.dart';
import '../../../shared/result/domain_failure.dart';
import '../domain/book_search.dart';
import '../domain/catalog_repository.dart';
import '../domain/emotion_shelf.dart';

enum CatalogStatus { loading, ready, error }

/// 감정 서가와 도서 검색 화면의 상태.
///
/// - 신규 추천 대상([Book.isRecommendable])인 도서만 다룬다. 비활성·초안 도서는
///   서가에도 검색 결과에도 나오지 않는다.
/// - 고른 감정 테마와 검색어는 **함께**(AND) 적용한다. 다시 읽어도 유지한다.
/// - 읽기를 다시 시작하면 그 전에 시작한 늦은 응답은 버린다.
/// - 로컬 카탈로그만 쓴다. 외부 검색은 이 ViewModel의 범위가 아니다.
class CatalogViewModel extends ChangeNotifier {
  CatalogViewModel({required this._catalog});

  final CatalogRepository _catalog;

  CatalogStatus _status = CatalogStatus.loading;
  DomainFailure? _failure;
  String? _catalogVersion;
  List<Book> _books = const [];
  EmotionTheme? _selectedTheme;
  String _query = '';
  List<Book>? _visible;
  int _generation = 0;
  bool _disposed = false;

  CatalogStatus get status => _status;

  /// [status]가 [CatalogStatus.error]일 때의 원인.
  DomainFailure? get failure => _failure;

  /// 마지막으로 읽은 카탈로그 파일의 버전. 읽기 전에는 null.
  String? get catalogVersion => _catalogVersion;

  /// 신규 추천 대상 도서 전부.
  List<Book> get books => _books;

  EmotionTheme? get selectedTheme => _selectedTheme;

  /// 사용자가 입력한 그대로의 검색어(공백 정리는 검색에만 쓴다).
  String get query => _query;

  /// 고른 테마와 검색어를 적용한 결과. 검색어가 있으면 검색 점수 순서이다.
  List<Book> get visibleBooks => _visible ??= _computeVisible();

  /// 읽기를 마쳤는데 보여 줄 책이 없을 때(테마가 비었거나 검색 결과가 없음).
  bool get isNoResults =>
      _status == CatalogStatus.ready && visibleBooks.isEmpty;

  /// 테마마다 신규 추천 대상 도서 수. 모든 테마를 [EmotionTheme] 선언 순서로 담는다.
  Map<EmotionTheme, int> get shelfCounts => {
    for (final entry in emotionShelves(_books).entries)
      entry.key: entry.value.length,
  };

  /// 처음 읽거나 오류 뒤 다시 시도할 때 호출한다. 고른 테마와 검색어는 유지한다.
  Future<void> load() async {
    if (_disposed) return;
    final generation = ++_generation;
    _status = CatalogStatus.loading;
    _visible = null;
    _notify();

    final listed = await _catalog.list();
    final version = await _catalog.catalogVersion();
    if (_isStale(generation)) return;

    final books = listed.valueOrNull;
    if (books == null) {
      _failure = listed.failureOrNull;
      _books = const [];
      _status = CatalogStatus.error;
    } else {
      _failure = null;
      _catalogVersion = version.valueOrNull;
      _books = List.unmodifiable([
        for (final book in books)
          if (book.isRecommendable) book,
      ]);
      _status = CatalogStatus.ready;
    }
    _visible = null;
    _notify();
  }

  /// 감정 테마를 고른다. null이면 모든 테마. 같은 값이면 알리지 않는다.
  void selectTheme(EmotionTheme? theme) {
    if (_disposed || theme == _selectedTheme) return;
    _selectedTheme = theme;
    _visible = null;
    _notify();
  }

  /// 검색어를 바꾼다. 같은 값이면 알리지 않는다.
  void setQuery(String query) {
    if (_disposed || query == _query) return;
    _query = query;
    _visible = null;
    _notify();
  }

  /// 테마와 검색어를 처음 상태로 되돌린다. 바뀐 것이 없으면 알리지 않는다.
  void clearFilters() {
    if (_disposed || (_selectedTheme == null && _query.isEmpty)) return;
    _selectedTheme = null;
    _query = '';
    _visible = null;
    _notify();
  }

  List<Book> _computeVisible() {
    if (_status != CatalogStatus.ready) return const [];
    final theme = _selectedTheme;
    final candidates = theme == null ? _books : emotionShelf(_books, theme);
    final searched = _query.trim().isEmpty
        ? candidates
        : searchBooks(candidates, _query);
    return List.unmodifiable(searched);
  }

  bool _isStale(int generation) => _disposed || generation != _generation;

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
