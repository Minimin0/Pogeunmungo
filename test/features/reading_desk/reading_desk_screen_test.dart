import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/theme.dart';
import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/features/book_card/presentation/book_card_view_model.dart';
import 'package:pogeunmungo/features/bookshelf/data/memory_bookshelf_repository.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/features/reading_desk/presentation/reading_desk_screen.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/messages/messages_ko.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

import '../../support/synthetic_book_card_args.dart';

const _active = '11111111-1111-4111-8111-111111111111';
const _retired = '33333333-3333-4333-8333-333333333333';
const _unknown = '99999999-9999-4999-8999-999999999999';
const _title = '합성 도서 1 (테스트 전용)';
const _summary = '실제 도서가 아닌 테스트용 소개문입니다.';

const _backKey = Key('reading_desk_back');
const _saveKey = Key('reading_desk_save');
const _removeKey = Key('reading_desk_remove');
const _anotherKey = Key('reading_desk_another');
const _restKey = Key('reading_desk_rest');
const _returnKey = Key('reading_desk_return');
const _retryKey = Key('reading_desk_retry');
const _loadingKey = Key('reading_desk_loading');
const _reasonKey = Key('reading_desk_reason');

CatalogRepository _catalog() => LocalCatalogRepository(
  loader: () async =>
      File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
);

class _Calls {
  int back = 0, another = 0, rest = 0, shop = 0;
}

Future<BookCardViewModel> _pump(
  WidgetTester tester, {
  String bookId = _active,
  String? reasonText,
  bool reasonIsPersonalized = false,
  CatalogRepository? catalog,
  _Calls? calls,
  double textScale = 1,
  bool load = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = calls ?? _Calls();
  final source = catalog ?? _catalog();
  final shelf = MemoryBookshelfRepository(
    catalog: source,
    userChanges: const Stream<String?>.empty(),
  );
  addTearDown(shelf.dispose);
  final vm = BookCardViewModel(
    catalog: source,
    shelf: shelf,
    args: reasonText == null
        ? BookCardArgs(bookId: bookId)
        : syntheticBookCardArgs(
            bookId,
            reason: reasonText,
            personalized: reasonIsPersonalized,
          ),
  );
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
        body: ReadingDeskScreen(
          viewModel: vm,
          onBack: () => c.back++,
          onRequestAnother: () => c.another++,
          onRest: () => c.rest++,
          onReturnToShop: () => c.shop++,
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

class _FailingCatalog implements CatalogRepository {
  _FailingCatalog(this.failure);
  final DomainFailure failure;
  @override
  Future<Result<String>> catalogVersion() async => Failure(failure);
  @override
  Future<Result<List<Book>>> list() async => Failure(failure);
  @override
  Future<Result<Book>> getById(String id) async => Failure(failure);
}

void main() {
  testWidgets('읽는 동안 진행 표시와 접근성 문구를 보인다', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, load: false);
    expect(find.byKey(_loadingKey), findsOneWidget);
    expect(find.bySemanticsLabel('열람 책상을 준비하는 중'), findsOneWidget);
    semantics.dispose();
  });

  group('D05 열람 책상', () {
    testWidgets('제목·저자·검수된 소개를 보인다', (tester) async {
      await _pump(tester);
      expect(find.text(_title), findsOneWidget);
      expect(find.textContaining('합성 저자'), findsOneWidget);
      expect(find.text(_summary), findsOneWidget);
    });

    testWidgets('추천 이유가 있으면 이유를, 맞춤일 때만 사서의 한 줄로 보인다', (tester) async {
      await _pump(
        tester,
        reasonText: '조용히 읽기 좋아요.',
        reasonIsPersonalized: true,
      );
      expect(find.byKey(_reasonKey), findsOneWidget);
      expect(find.text('조용히 읽기 좋아요.'), findsOneWidget);
      expect(find.text('사서의 한 줄'), findsOneWidget);
    });

    testWidgets('맞춤이 아닌 이유는 책 소개 한 줄이고 맞춤처럼 보이지 않는다', (tester) async {
      await _pump(tester, reasonText: '조용히 읽기 좋아요.');
      expect(find.text('책 소개 한 줄'), findsOneWidget);
      expect(find.text('사서의 한 줄'), findsNothing);
    });

    testWidgets('이유가 없으면 이유 영역이 없다', (tester) async {
      await _pump(tester);
      expect(find.byKey(_reasonKey), findsNothing);
    });

    testWidgets('책 본문을 제공하지 않으며 안내한다', (tester) async {
      await _pump(tester);
      expect(find.text('책 본문은 제공하지 않아요. 책은 직접 구해 읽어 주세요.'), findsOneWidget);
    });

    testWidgets('공감 수 같은 사회 반응 요소가 없다', (tester) async {
      await _pump(tester);
      expect(find.textContaining('공감'), findsNothing);
      expect(find.textContaining('위로받았어요'), findsNothing);
    });
  });

  group('행동', () {
    testWidgets('일어나기는 호출한 카드로 돌아간다(D05 뒤로)', (tester) async {
      final calls = _Calls();
      await _pump(tester, calls: calls);
      await tester.tap(find.byKey(_backKey));
      expect(calls.back, 1);
    });

    testWidgets('다른 책·휴식·서점 복귀를 알린다', (tester) async {
      final calls = _Calls();
      await _pump(tester, calls: calls);
      await tester.tap(find.byKey(_anotherKey));
      await tester.tap(find.byKey(_restKey));
      await tester.ensureVisible(find.byKey(_returnKey));
      await tester.tap(find.byKey(_returnKey));
      expect([calls.another, calls.rest, calls.shop], [1, 1, 1]);
    });

    testWidgets('책장에 보관하고 다시 빼기를 누를 수 있다(D05 → J03)', (tester) async {
      await _pump(tester);
      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_saveKey), findsNothing);
      expect(find.byKey(_removeKey), findsOneWidget);
      await tester.tap(find.byKey(_removeKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_saveKey), findsOneWidget);
    });

    testWidgets('더 이상 추천하지 않는 책은 보관할 수 없다고 안내한다', (tester) async {
      await _pump(tester, bookId: _retired);
      expect(find.byKey(_saveKey), findsNothing);
      expect(find.text('지금은 책장에 보관할 수 없는 책이에요'), findsOneWidget);
    });
  });

  group('읽기 실패', () {
    testWidgets('다시 시도할 수 있으면 버튼을 보이고 원인 코드는 숨긴다', (tester) async {
      await _pump(
        tester,
        catalog: _FailingCatalog(
          DomainFailure.of(DomainErrorCode.storageFailure),
        ),
      );
      expect(find.text('열람 책상을 열지 못했어요'), findsOneWidget);
      expect(find.byKey(_retryKey), findsOneWidget);
      expect(find.textContaining('DomainFailure'), findsNothing);
      expect(find.byKey(_backKey), findsOneWidget, reason: '실패해도 돌아갈 수 있다');
    });

    testWidgets('다시 시도할 수 없으면 버튼이 없고 책 없음 문구를 쓴다', (tester) async {
      await _pump(tester, bookId: _unknown);
      expect(find.byKey(_retryKey), findsNothing);
      expect(find.text(messageFor(MessageKeys.bookNotFound)), findsOneWidget);
    });
  });

  testWidgets('글자를 2배로 키워도 넘침 오류 없이 그려진다', (tester) async {
    await _pump(
      tester,
      reasonText: '조용히 읽기 좋아요. ' * 10,
      reasonIsPersonalized: true,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
