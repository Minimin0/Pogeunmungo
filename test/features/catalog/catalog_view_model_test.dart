import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/presentation/catalog_view_model.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

/// 합성 카탈로그: 도서 1·2는 신규 추천 대상, 3은 비활성, 4는 초안.
String _fixture() =>
    File('test/fixtures/catalog_synthetic.json').readAsStringSync();

CatalogRepository _local([String? source]) =>
    LocalCatalogRepository(loader: () async => source ?? _fixture());

Future<CatalogViewModel> _ready([CatalogRepository? repository]) async {
  final vm = CatalogViewModel(catalog: repository ?? _local());
  addTearDown(vm.dispose);
  await vm.load();
  return vm;
}

List<String> _titles(CatalogViewModel vm) => [
  for (final book in vm.visibleBooks) book.title,
];

/// 호출마다 완료 시점을 테스트가 정하는 저장소.
class _ManualCatalog implements CatalogRepository {
  final lists = <Completer<Result<List<Book>>>>[];

  @override
  Future<Result<String>> catalogVersion() async => const Success('manual');

  @override
  Future<Result<List<Book>>> list() {
    final completer = Completer<Result<List<Book>>>();
    lists.add(completer);
    return completer.future;
  }

  @override
  Future<Result<Book>> getById(String id) =>
      throw UnimplementedError('이 테스트는 getById를 쓰지 않는다');
}

void main() {
  group('불러오기', () {
    test('처음에는 loading이고 책이 없다', () {
      final vm = CatalogViewModel(catalog: _local());
      addTearDown(vm.dispose);
      expect(vm.status, CatalogStatus.loading);
      expect(vm.books, isEmpty);
      expect(vm.visibleBooks, isEmpty);
      expect(vm.isNoResults, isFalse);
    });

    test('불러오면 ready가 되고 신규 추천 대상만 담는다', () async {
      final vm = await _ready();
      expect(vm.status, CatalogStatus.ready);
      expect(vm.catalogVersion, '2026.11.30-synthetic');
      expect(
        [for (final b in vm.books) b.title],
        ['합성 도서 1 (테스트 전용)', '합성 도서 2 (테스트 전용)'],
      );
    });

    test('불러오는 동안 loading을 알리고 끝나면 알린다', () async {
      final vm = CatalogViewModel(catalog: _local());
      addTearDown(vm.dispose);
      final seen = <CatalogStatus>[];
      vm.addListener(() => seen.add(vm.status));
      await vm.load();
      expect(seen, [CatalogStatus.loading, CatalogStatus.ready]);
    });

    test('카탈로그를 읽지 못하면 error와 원인을 담고 다시 시도하면 회복한다', () async {
      var broken = true;
      final repository = LocalCatalogRepository(
        loader: () async {
          if (broken) throw const FileSystemException('읽기 실패');
          return _fixture();
        },
      );
      final vm = await _ready(repository);
      expect(vm.status, CatalogStatus.error);
      expect(vm.failure?.code, DomainErrorCode.storageFailure);
      expect(vm.failure?.retryable, isTrue);
      expect(vm.books, isEmpty);
      expect(vm.isNoResults, isFalse);

      broken = false;
      await vm.load();
      expect(vm.status, CatalogStatus.ready);
      expect(vm.failure, isNull);
      expect(vm.books, hasLength(2));
    });

    test('도서 목록은 바꿀 수 없다', () async {
      final vm = await _ready();
      expect(() => vm.books.add(vm.books.first), throwsUnsupportedError);
      expect(() => vm.visibleBooks.add(vm.books.first), throwsUnsupportedError);
    });
  });

  group('감정 서가', () {
    test('처음에는 테마를 고르지 않아 모든 책이 보인다', () async {
      final vm = await _ready();
      expect(vm.selectedTheme, isNull);
      expect(vm.visibleBooks, hasLength(2));
    });

    test('테마를 고르면 그 테마가 태그된 책만 보인다', () async {
      final vm = await _ready();
      vm.selectTheme(EmotionTheme.tiredDay);
      expect(_titles(vm), ['합성 도서 1 (테스트 전용)']);
      vm.selectTheme(EmotionTheme.freshStart);
      expect(_titles(vm), ['합성 도서 2 (테스트 전용)']);
    });

    test('테마를 null로 고르면 다시 모든 책이 보인다', () async {
      final vm = await _ready();
      vm.selectTheme(EmotionTheme.tiredDay);
      vm.selectTheme(null);
      expect(vm.visibleBooks, hasLength(2));
    });

    test('비활성·초안 도서는 해당 테마를 골라도 보이지 않고 서가가 비어 있다', () async {
      final vm = await _ready();
      vm.selectTheme(EmotionTheme.selfDoubt); // 도서 3(비활성)만 태그됨
      expect(vm.visibleBooks, isEmpty);
      expect(vm.isNoResults, isTrue);
      vm.selectTheme(EmotionTheme.hardRelationships); // 도서 4(초안)만 태그됨
      expect(vm.visibleBooks, isEmpty);
      expect(vm.isNoResults, isTrue);
    });

    test('테마별 권수를 모든 테마에 대해 알려 준다', () async {
      final vm = await _ready();
      expect(vm.shelfCounts, {
        EmotionTheme.tiredDay: 1,
        EmotionTheme.anxiousNight: 1,
        EmotionTheme.hardRelationships: 0,
        EmotionTheme.selfDoubt: 0,
        EmotionTheme.freshStart: 1,
      });
    });
  });

  group('검색', () {
    test('검색어가 있으면 일치하는 책만 보인다', () async {
      final vm = await _ready();
      vm.setQuery('도서 1');
      expect(_titles(vm), ['합성 도서 1 (테스트 전용)']);
    });

    test('앞뒤 공백과 대소문자는 무시한다', () async {
      final vm = await _ready();
      vm.setQuery('   도서 2   ');
      expect(_titles(vm), ['합성 도서 2 (테스트 전용)']);
    });

    test('빈 검색어나 공백만 있는 검색어는 검색하지 않고 전체를 보인다', () async {
      final vm = await _ready();
      vm.setQuery('   ');
      expect(vm.visibleBooks, hasLength(2));
      expect(vm.isNoResults, isFalse);
    });

    test('일치하는 책이 없으면 isNoResults이다', () async {
      final vm = await _ready();
      vm.setQuery('없는책');
      expect(vm.visibleBooks, isEmpty);
      expect(vm.isNoResults, isTrue);
    });

    test('검색어는 비활성·초안 도서와 일치해도 결과에 넣지 않는다', () async {
      final vm = await _ready();
      vm.setQuery('비활성');
      expect(vm.visibleBooks, isEmpty);
      vm.setQuery('초안');
      expect(vm.visibleBooks, isEmpty);
    });

    test('테마와 검색어는 함께 적용된다(AND)', () async {
      final vm = await _ready();
      vm.setQuery('합성');
      expect(vm.visibleBooks, hasLength(2));
      vm.selectTheme(EmotionTheme.freshStart);
      expect(_titles(vm), ['합성 도서 2 (테스트 전용)']);
      vm.setQuery('도서 1');
      expect(vm.visibleBooks, isEmpty);
      expect(vm.isNoResults, isTrue);
    });

    test('키워드로도 찾는다', () async {
      final vm = await _ready();
      vm.setQuery('위로');
      expect(_titles(vm), ['합성 도서 1 (테스트 전용)']);
    });

    test('필터를 모두 지우면 처음 상태로 돌아간다', () async {
      final vm = await _ready();
      vm.selectTheme(EmotionTheme.freshStart);
      vm.setQuery('없는책');
      vm.clearFilters();
      expect(vm.selectedTheme, isNull);
      expect(vm.query, '');
      expect(vm.visibleBooks, hasLength(2));
    });

    test('입력한 검색어는 그대로 보관한다(공백 정리는 검색에만 쓴다)', () async {
      final vm = await _ready();
      vm.setQuery('  도서 ');
      expect(vm.query, '  도서 ');
    });
  });

  group('알림', () {
    test('같은 값을 다시 고르면 알리지 않는다', () async {
      final vm = await _ready();
      vm.selectTheme(EmotionTheme.tiredDay);
      vm.setQuery('도서');
      var notified = 0;
      vm.addListener(() => notified++);
      vm.selectTheme(EmotionTheme.tiredDay);
      vm.setQuery('도서');
      vm.clearFilters();
      expect(notified, 1); // clearFilters만 실제 변화
      notified = 0;
      vm.clearFilters();
      expect(notified, 0);
    });

    test('다시 불러와도 고른 테마와 검색어는 유지한다', () async {
      final vm = await _ready();
      vm.selectTheme(EmotionTheme.freshStart);
      vm.setQuery('합성');
      await vm.load();
      expect(vm.selectedTheme, EmotionTheme.freshStart);
      expect(vm.query, '합성');
      expect(_titles(vm), ['합성 도서 2 (테스트 전용)']);
    });
  });

  group('늦은 응답과 해제', () {
    test('먼저 시작한 읽기의 늦은 응답은 버린다', () async {
      final manual = _ManualCatalog();
      final vm = CatalogViewModel(catalog: manual);
      addTearDown(vm.dispose);
      final book = (await _ready()).books.first;

      final first = vm.load();
      final second = vm.load();
      manual.lists[1].complete(Success([book]));
      await second;
      expect(vm.books, hasLength(1));

      manual.lists[0].complete(
        Failure(DomainFailure.of(DomainErrorCode.storageFailure)),
      );
      await first;
      expect(vm.status, CatalogStatus.ready);
      expect(vm.books, hasLength(1));
    });

    test('다시 읽는 동안에는 이전 목록을 보여 주지 않고 결과 없음도 아니다', () async {
      final manual = _ManualCatalog();
      final vm = CatalogViewModel(catalog: manual);
      addTearDown(vm.dispose);
      final book = (await _ready()).books.first;
      final first = vm.load();
      manual.lists[0].complete(Success([book]));
      await first;
      expect(vm.visibleBooks, hasLength(1));

      final second = vm.load();
      expect(vm.status, CatalogStatus.loading);
      expect(vm.visibleBooks, isEmpty);
      expect(vm.isNoResults, isFalse);
      manual.lists[1].complete(Success([book]));
      await second;
      expect(vm.visibleBooks, hasLength(1));
    });

    test('다시 읽기에 실패하면 이전 목록을 비우고 error가 된다', () async {
      final manual = _ManualCatalog();
      final vm = CatalogViewModel(catalog: manual);
      addTearDown(vm.dispose);
      final book = (await _ready()).books.first;
      final first = vm.load();
      manual.lists[0].complete(Success([book]));
      await first;

      final second = vm.load();
      manual.lists[1].complete(
        Failure(DomainFailure.of(DomainErrorCode.storageFailure)),
      );
      await second;
      expect(vm.status, CatalogStatus.error);
      expect(vm.books, isEmpty);
      expect(vm.visibleBooks, isEmpty);
    });

    test('해제한 뒤에는 알리지 않고 예외도 던지지 않는다', () async {
      final manual = _ManualCatalog();
      final vm = CatalogViewModel(catalog: manual);
      var notified = 0;
      vm.addListener(() => notified++);
      final pending = vm.load();
      final before = notified;
      vm.dispose();
      manual.lists.single.complete(const Success(<Book>[]));
      await pending;
      expect(notified, before);

      vm.selectTheme(EmotionTheme.tiredDay);
      vm.setQuery('도서');
      vm.clearFilters();
      await vm.load();
      expect(notified, before);
    });

    test('dispose를 두 번 불러도 안전하다', () async {
      final vm = CatalogViewModel(catalog: _local());
      vm.dispose();
      expect(vm.dispose, returnsNormally);
    });
  });

  test('검색 결과는 점수 순서를 따른다(제목 일치가 키워드 일치보다 앞)', () async {
    final json = jsonDecode(_fixture()) as Map<String, Object?>;
    final books = [
      for (final b in json['books']! as List)
        Map<String, Object?>.from(b as Map),
    ];
    // 도서 1: 키워드에만 '휴식', 도서 2: 제목에 '휴식'
    books[1]['title'] = '휴식 이야기';
    books[1]['keywords'] = <String>[];
    json['books'] = books;
    final vm = await _ready(_local(jsonEncode(json)));
    vm.setQuery('휴식');
    expect(_titles(vm), ['휴식 이야기', '합성 도서 1 (테스트 전용)']);
  });
}
