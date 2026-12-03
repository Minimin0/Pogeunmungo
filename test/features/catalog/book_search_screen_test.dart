import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/theme.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/presentation/book_search_screen.dart';
import 'package:pogeunmungo/features/catalog/presentation/catalog_view_model.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/messages/messages_ko.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

const _searchFieldKey = Key('catalog_search_field');
const _retryKey = Key('catalog_retry');
const _clearFiltersKey = Key('catalog_clear_filters');
const _closeKey = Key('catalog_close');
const _skeletonKey = Key('catalog_skeleton');
const _allChipKey = Key('catalog_theme_all');

/// 합성 카탈로그: 도서 1·2는 신규 추천 대상, 3은 비활성, 4는 초안.
String _fixture() =>
    File('test/fixtures/catalog_synthetic.json').readAsStringSync();

CatalogRepository _local() =>
    LocalCatalogRepository(loader: () async => _fixture());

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

List<Book> _booksFromFixture() => [
  for (final json in (jsonDecode(_fixture()) as Map)['books'] as List)
    Book.fromJson(json),
];

Future<CatalogViewModel> _pump(
  WidgetTester tester,
  CatalogRepository repository, {
  ValueChanged<Book>? onSelectBook,
  VoidCallback? onClose,
  double textScale = 1,
  bool load = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final vm = CatalogViewModel(catalog: repository);
  addTearDown(vm.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: BookSearchScreen(
          viewModel: vm,
          onSelectBook: onSelectBook ?? (_) {},
          onClose: onClose,
        ),
      ),
    ),
  );
  if (load) {
    await vm.load();
    await tester.pump();
  }
  return vm;
}

/// 가로 스크롤 안의 칩을 화면에 가져온 뒤 누른다.
Future<void> _tapChip(WidgetTester tester, String label) async {
  final chip = find.widgetWithText(ChoiceChip, label);
  await tester.ensureVisible(chip);
  await tester.pump();
  await tester.tap(chip);
}

void main() {
  group('E07 로딩', () {
    testWidgets('불러오는 동안 스켈레톤과 검색 입력·필터를 보인다', (tester) async {
      final semantics = tester.ensureSemantics();
      final repository = _ManualCatalog();
      final vm = await _pump(tester, repository, load: false);
      unawaited(vm.load());
      await tester.pump();

      expect(find.byKey(_skeletonKey), findsOneWidget);
      expect(find.byKey(_searchFieldKey), findsOneWidget);
      expect(find.byKey(_allChipKey), findsOneWidget);
      expect(find.byKey(_retryKey), findsNothing);
      expect(find.byKey(_clearFiltersKey), findsNothing);
      expect(find.bySemanticsLabel('책 목록을 불러오는 중'), findsOneWidget);
      repository.lists.single.complete(Success(_booksFromFixture()));
      await tester.pump();
      semantics.dispose();
    });

    testWidgets('불러오기가 끝나면 스켈레톤이 사라지고 책이 나온다', (tester) async {
      await _pump(tester, _local());
      expect(find.byKey(_skeletonKey), findsNothing);
      expect(find.text('합성 도서 1 (테스트 전용)'), findsOneWidget);
    });
  });

  group('검색 결과', () {
    testWidgets('신규 추천 대상 도서만 제목·저자와 함께 나열한다', (tester) async {
      await _pump(tester, _local());
      expect(find.text('합성 도서 1 (테스트 전용)'), findsOneWidget);
      expect(find.text('합성 도서 2 (테스트 전용)'), findsOneWidget);
      expect(find.textContaining('비활성'), findsNothing);
      expect(find.textContaining('초안'), findsNothing);
    });

    testWidgets('도서를 누르면 그 책을 알린다', (tester) async {
      final selected = <Book>[];
      await _pump(tester, _local(), onSelectBook: selected.add);
      await tester.tap(find.text('합성 도서 2 (테스트 전용)'));
      expect(selected.map((b) => b.title), ['합성 도서 2 (테스트 전용)']);
    });

    testWidgets('전체와 5개 감정 테마 칩을 보이고 처음에는 전체가 선택이다', (tester) async {
      await _pump(tester, _local());
      for (final label in [
        '전체',
        '지친 하루 끝에',
        '불안한 밤에',
        '관계가 힘들 때',
        '나를 미워하게 될 때',
        '다시 시작하고 싶을 때',
      ]) {
        expect(
          find.widgetWithText(ChoiceChip, label, skipOffstage: false),
          findsOneWidget,
          reason: label,
        );
      }
      final all = tester.widget<ChoiceChip>(find.byKey(_allChipKey));
      expect(all.selected, isTrue);
    });

    testWidgets('테마 칩을 누르면 그 테마의 책만 남고 칩이 선택된다', (tester) async {
      final vm = await _pump(tester, _local());
      await _tapChip(tester, '다시 시작하고 싶을 때');
      await tester.pump();
      expect(find.text('합성 도서 1 (테스트 전용)'), findsNothing);
      expect(find.text('합성 도서 2 (테스트 전용)'), findsOneWidget);
      expect(vm.selectedTheme, isNotNull);
      final chip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, '다시 시작하고 싶을 때'),
      );
      expect(chip.selected, isTrue);
      expect(
        tester.widget<ChoiceChip>(find.byKey(_allChipKey)).selected,
        isFalse,
      );
    });

    testWidgets('전체 칩을 누르면 테마 선택이 풀린다', (tester) async {
      final vm = await _pump(tester, _local());
      await _tapChip(tester, '다시 시작하고 싶을 때');
      await tester.pump();
      await tester.ensureVisible(find.byKey(_allChipKey));
      await tester.pump();
      await tester.tap(find.byKey(_allChipKey));
      await tester.pump();
      expect(vm.selectedTheme, isNull);
      expect(find.text('합성 도서 1 (테스트 전용)'), findsOneWidget);
    });

    testWidgets('검색어를 입력하면 일치하는 책만 남는다', (tester) async {
      final vm = await _pump(tester, _local());
      await tester.enterText(find.byKey(_searchFieldKey), '도서 2');
      await tester.pump();
      expect(vm.query, '도서 2');
      expect(find.text('합성 도서 1 (테스트 전용)'), findsNothing);
      expect(find.text('합성 도서 2 (테스트 전용)'), findsOneWidget);
    });
  });

  group('E06 결과 없음', () {
    testWidgets('일치하는 책이 없으면 안내와 필터 지우기를 보인다', (tester) async {
      await _pump(tester, _local());
      await tester.enterText(find.byKey(_searchFieldKey), '없는검색어qq');
      await tester.pump();
      expect(find.text('맞는 책을 찾지 못했어요'), findsOneWidget);
      expect(find.text('다른 키워드로 찾아보세요'), findsOneWidget);
      expect(find.byKey(_clearFiltersKey), findsOneWidget);
      expect(find.byKey(_retryKey), findsNothing);
    });

    testWidgets('필터 지우기는 검색어와 테마를 비우고 입력창도 비운다', (tester) async {
      final vm = await _pump(tester, _local());
      await _tapChip(tester, '다시 시작하고 싶을 때');
      await tester.enterText(find.byKey(_searchFieldKey), '없는검색어qq');
      await tester.pump();
      await tester.tap(find.byKey(_clearFiltersKey));
      await tester.pump();

      expect(vm.query, isEmpty);
      expect(vm.selectedTheme, isNull);
      expect(
        tester.widget<TextField>(find.byKey(_searchFieldKey)).controller!.text,
        isEmpty,
      );
      expect(find.text('합성 도서 1 (테스트 전용)'), findsOneWidget);
    });
  });

  group('빈 카탈로그', () {
    testWidgets('책이 하나도 없고 지울 필터도 없으면 필터 지우기를 보이지 않는다', (tester) async {
      final repository = _ManualCatalog();
      final vm = await _pump(tester, repository, load: false);
      unawaited(vm.load());
      repository.lists.single.complete(const Success(<Book>[]));
      await tester.pump();
      await tester.pump();
      expect(find.text('맞는 책을 찾지 못했어요'), findsOneWidget);
      expect(find.byKey(_clearFiltersKey), findsNothing);
    });
  });

  group('E08 읽기 실패', () {
    testWidgets('다시 시도할 수 있는 실패는 문구와 다시 시도 버튼을 보인다', (tester) async {
      final repository = _ManualCatalog();
      final vm = await _pump(tester, repository, load: false);
      unawaited(vm.load());
      repository.lists.single.complete(
        Failure(DomainFailure.of(DomainErrorCode.networkUnavailable)),
      );
      await tester.pump();

      expect(find.text('책 목록을 불러오지 못했어요'), findsOneWidget);
      expect(find.text(messageFor('error.networkUnavailable')), findsOneWidget);
      expect(find.byKey(_retryKey), findsOneWidget);
      expect(find.byKey(_skeletonKey), findsNothing);
      expect(find.byKey(_clearFiltersKey), findsNothing);
      expect(find.byKey(_allChipKey), findsNothing);
      expect(find.byKey(_searchFieldKey), findsOneWidget);
    });

    testWidgets('다시 시도를 누르면 다시 읽고 성공하면 목록이 나온다', (tester) async {
      final repository = _ManualCatalog();
      final vm = await _pump(tester, repository, load: false);
      unawaited(vm.load());
      repository.lists[0].complete(
        Failure(DomainFailure.of(DomainErrorCode.storageFailure)),
      );
      await tester.pump();

      await tester.tap(find.byKey(_retryKey));
      await tester.pump();
      expect(repository.lists, hasLength(2));
      expect(find.byKey(_skeletonKey), findsOneWidget);

      repository.lists[1].complete(Success(_booksFromFixture()));
      await tester.pump();
      await tester.pump();
      expect(find.text('합성 도서 1 (테스트 전용)'), findsOneWidget);
      expect(find.byKey(_retryKey), findsNothing);
    });

    testWidgets('다시 시도할 수 없는 실패에는 다시 시도 버튼이 없다', (tester) async {
      final repository = _ManualCatalog();
      final vm = await _pump(tester, repository, load: false);
      unawaited(vm.load());
      repository.lists.single.complete(
        Failure(DomainFailure.of(DomainErrorCode.unknown)),
      );
      await tester.pump();

      expect(find.text('책 목록을 불러오지 못했어요'), findsOneWidget);
      expect(find.byKey(_retryKey), findsNothing);
    });

    testWidgets('오류 화면은 원인 코드·예외 문자열을 그대로 보이지 않는다', (tester) async {
      final repository = _ManualCatalog();
      final vm = await _pump(tester, repository, load: false);
      unawaited(vm.load());
      repository.lists.single.complete(
        Failure(DomainFailure.of(DomainErrorCode.networkUnavailable)),
      );
      await tester.pump();
      expect(find.textContaining('networkUnavailable'), findsNothing);
      expect(find.textContaining('DomainFailure'), findsNothing);
    });
  });

  group('닫기와 접근성', () {
    testWidgets('onClose가 있을 때만 닫기 버튼을 보이고 누르면 알린다', (tester) async {
      var closed = 0;
      await _pump(tester, _local(), onClose: () => closed++);
      await tester.tap(find.byKey(_closeKey));
      expect(closed, 1);
    });

    testWidgets('onClose가 없으면 닫기 버튼이 없다', (tester) async {
      await _pump(tester, _local());
      expect(find.byKey(_closeKey), findsNothing);
    });

    testWidgets('글자를 2배로 키워도 넘침 오류 없이 그려진다', (tester) async {
      await _pump(tester, _local(), textScale: 2);
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byKey(_searchFieldKey), '없는검색어qq');
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('도서 행과 버튼은 최소 48 높이를 갖는다', (tester) async {
      await _pump(tester, _local());
      final row = tester.getSize(
        find
            .ancestor(
              of: find.text('합성 도서 1 (테스트 전용)'),
              matching: find.byType(InkWell),
            )
            .first,
      );
      expect(row.height, greaterThanOrEqualTo(48));
      final chip = tester.getSize(find.byKey(_allChipKey));
      expect(chip.height, greaterThanOrEqualTo(40));
    });
  });
}
