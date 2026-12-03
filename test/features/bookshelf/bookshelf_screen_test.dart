import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/theme.dart';
import 'package:pogeunmungo/features/bookshelf/domain/bookshelf_item.dart';
import 'package:pogeunmungo/features/bookshelf/domain/bookshelf_repository.dart';
import 'package:pogeunmungo/features/bookshelf/presentation/bookshelf_screen.dart';
import 'package:pogeunmungo/features/bookshelf/presentation/bookshelf_view_model.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/shared/messages/messages_ko.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

const _first = '11111111-1111-4111-8111-111111111111';
const _second = '22222222-2222-4222-8222-222222222222';
const _retired = '33333333-3333-4333-8333-333333333333';
const _missing = '99999999-9999-4999-8999-999999999999';
const _firstTitle = '합성 도서 1 (테스트 전용)';
const _secondTitle = '합성 도서 2 (테스트 전용)';

const _loadingKey = Key('bookshelf_loading');
const _emptyKey = Key('bookshelf_empty');
const _findKey = Key('bookshelf_find');
const _retryKey = Key('bookshelf_retry');
const _closeKey = Key('bookshelf_close');
const _confirmKey = Key('bookshelf_confirm_remove');
const _cancelKey = Key('bookshelf_cancel_remove');

Key _removeKey(String id) => Key('bookshelf_remove_$id');

CatalogRepository _catalog() => LocalCatalogRepository(
  loader: () async =>
      File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
);

BookshelfItem _item(String id, int minute) =>
    BookshelfItem(bookId: id, savedAt: DateTime.utc(2026, 12, 1, 9, minute));

/// 항목을 직접 정하고 실패를 주입하는 책장.
class _FakeShelf implements BookshelfRepository {
  _FakeShelf(this.items);

  List<BookshelfItem> items;
  DomainFailure? listFailure;
  DomainFailure? removeFailure;
  int listCalls = 0;
  final removed = <String>[];

  @override
  Future<Result<List<BookshelfItem>>> list() async {
    listCalls++;
    final failure = listFailure;
    return failure == null ? Success(List.of(items)) : Failure(failure);
  }

  @override
  Future<Result<BookshelfItem>> save({
    required String bookId,
    required String catalogVersion,
  }) => throw UnimplementedError('이 테스트는 save를 쓰지 않는다');

  @override
  Future<Result<void>> remove(String bookId) async {
    final failure = removeFailure;
    if (failure != null) return Failure(failure);
    removed.add(bookId);
    items = [
      for (final item in items)
        if (item.bookId != bookId) item,
    ];
    return const Success(null);
  }

  @override
  void dispose() {}
}

Future<BookshelfViewModel> _pump(
  WidgetTester tester,
  _FakeShelf shelf, {
  ValueChanged<String>? onOpenBook,
  VoidCallback? onFindBooks,
  VoidCallback? onClose,
  double textScale = 1,
  bool load = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final vm = BookshelfViewModel(shelf: shelf, catalog: _catalog());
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
        body: BookshelfScreen(
          viewModel: vm,
          onOpenBook: onOpenBook ?? (_) {},
          onFindBooks: onFindBooks,
          onClose: onClose,
        ),
      ),
    ),
  );
  if (load) {
    await vm.load();
    await tester.pumpAndSettle();
  }
  return vm;
}

void main() {
  group('불러오는 중', () {
    testWidgets('읽는 동안 진행 표시와 접근성 문구를 보인다', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, _FakeShelf([]), load: false);
      expect(find.byKey(_loadingKey), findsOneWidget);
      expect(find.bySemanticsLabel('책장을 불러오는 중'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('J01 책장', () {
    testWidgets('보관한 책을 최근에 보관한 순서대로 나열한다', (tester) async {
      await _pump(tester, _FakeShelf([_item(_second, 30), _item(_first, 10)]));
      final firstY = tester.getTopLeft(find.text(_secondTitle)).dy;
      final secondY = tester.getTopLeft(find.text(_firstTitle)).dy;
      expect(firstY, lessThan(secondY));
      expect(find.text('나만의 책장'), findsOneWidget);
    });

    testWidgets('더 이상 추천하지 않는 책도 남아 있고 안내를 보인다', (tester) async {
      await _pump(tester, _FakeShelf([_item(_retired, 10)]));
      expect(find.textContaining('합성 도서 3'), findsOneWidget);
      expect(find.text('더 이상 새로 추천하지 않는 책이에요'), findsOneWidget);
    });

    testWidgets('책을 누르면 그 책의 ID를 알린다', (tester) async {
      final opened = <String>[];
      await _pump(
        tester,
        _FakeShelf([_item(_first, 10)]),
        onOpenBook: opened.add,
      );
      await tester.tap(find.text(_firstTitle));
      expect(opened, [_first]);
    });

    testWidgets('카탈로그에 없는 책은 안내와 함께 빼기만 가능하다', (tester) async {
      final opened = <String>[];
      await _pump(
        tester,
        _FakeShelf([_item(_missing, 10)]),
        onOpenBook: opened.add,
      );
      expect(find.text('책 정보를 찾을 수 없어요'), findsOneWidget);
      await tester.tap(find.text('책 정보를 찾을 수 없어요'));
      expect(opened, isEmpty);
      expect(find.byKey(_removeKey(_missing)), findsOneWidget);
    });
  });

  group('J02 빈 책장', () {
    testWidgets('보관한 책이 없으면 안내와 책 찾기 버튼을 보인다', (tester) async {
      var found = 0;
      await _pump(tester, _FakeShelf([]), onFindBooks: () => found++);
      expect(find.byKey(_emptyKey), findsOneWidget);
      expect(find.text('아직 보관한 책이 없어요'), findsOneWidget);
      await tester.tap(find.byKey(_findKey));
      expect(found, 1);
    });

    testWidgets('onFindBooks가 없으면 책 찾기 버튼이 없다', (tester) async {
      await _pump(tester, _FakeShelf([]));
      expect(find.byKey(_findKey), findsNothing);
    });
  });

  group('J04 빼기 확인', () {
    testWidgets('빼기를 누르면 확인을 묻고 취소하면 그대로 둔다', (tester) async {
      final shelf = _FakeShelf([_item(_first, 10)]);
      await _pump(tester, shelf);
      await tester.tap(find.byKey(_removeKey(_first)));
      await tester.pumpAndSettle();
      expect(find.text('책장에서 뺄까요?'), findsOneWidget);
      expect(find.text('다시 보관할 수 있어요.'), findsOneWidget);

      await tester.tap(find.byKey(_cancelKey));
      await tester.pumpAndSettle();
      expect(shelf.removed, isEmpty);
      expect(find.text(_firstTitle), findsOneWidget);
    });

    testWidgets('확인하면 책장에서 사라지고 빈 책장이 된다', (tester) async {
      final shelf = _FakeShelf([_item(_first, 10)]);
      await _pump(tester, shelf);
      await tester.tap(find.byKey(_removeKey(_first)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_confirmKey));
      await tester.pumpAndSettle();
      expect(shelf.removed, [_first]);
      expect(find.text(_firstTitle), findsNothing);
      expect(find.byKey(_emptyKey), findsOneWidget);
    });

    testWidgets('빼기에 실패하면 안내를 보이고 책은 남는다', (tester) async {
      final shelf = _FakeShelf([_item(_first, 10)])
        ..removeFailure = DomainFailure.of(DomainErrorCode.storageFailure);
      await _pump(tester, shelf);
      await tester.tap(find.byKey(_removeKey(_first)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_confirmKey));
      await tester.pumpAndSettle();
      expect(find.text(messageFor('error.storageFailure')), findsOneWidget);
      expect(find.text(_firstTitle), findsOneWidget);
    });
  });

  group('읽기 실패', () {
    testWidgets('다시 시도할 수 있으면 문구와 버튼을 보이고 누르면 다시 읽는다', (tester) async {
      final shelf = _FakeShelf([_item(_first, 10)])
        ..listFailure = DomainFailure.of(DomainErrorCode.storageFailure);
      await _pump(tester, shelf);
      expect(find.text('책장을 불러오지 못했어요'), findsOneWidget);
      expect(find.byKey(_retryKey), findsOneWidget);

      shelf.listFailure = null;
      await tester.tap(find.byKey(_retryKey));
      await tester.pumpAndSettle();
      expect(find.text(_firstTitle), findsOneWidget);
      expect(find.byKey(_retryKey), findsNothing);
    });

    testWidgets('다시 시도할 수 없으면 버튼이 없고 원인 코드는 보이지 않는다', (tester) async {
      final shelf = _FakeShelf([])
        ..listFailure = DomainFailure.of(DomainErrorCode.unknown);
      await _pump(tester, shelf);
      expect(find.text('책장을 불러오지 못했어요'), findsOneWidget);
      expect(find.byKey(_retryKey), findsNothing);
      expect(find.textContaining('DomainFailure'), findsNothing);
    });
  });

  group('닫기·접근성', () {
    testWidgets('onClose가 있을 때만 닫기를 보이고 누르면 알린다', (tester) async {
      var closed = 0;
      await _pump(tester, _FakeShelf([]), onClose: () => closed++);
      await tester.tap(find.byKey(_closeKey));
      expect(closed, 1);
    });

    testWidgets('onClose가 없으면 닫기 버튼이 없다', (tester) async {
      await _pump(tester, _FakeShelf([]));
      expect(find.byKey(_closeKey), findsNothing);
    });

    testWidgets('글자를 2배로 키워도 넘침 오류 없이 그려진다', (tester) async {
      await _pump(
        tester,
        _FakeShelf([_item(_first, 10), _item(_second, 20)]),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(_removeKey(_first)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
