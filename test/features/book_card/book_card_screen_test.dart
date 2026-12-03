import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/theme.dart';
import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/features/book_card/presentation/book_card_screen.dart';
import 'package:pogeunmungo/features/book_card/presentation/book_card_view_model.dart';
import 'package:pogeunmungo/features/bookshelf/data/memory_bookshelf_repository.dart';
import 'package:pogeunmungo/features/bookshelf/domain/bookshelf_repository.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/shared/assets/app_assets.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

import '../../support/synthetic_book_card_args.dart';

const _active = '11111111-1111-4111-8111-111111111111';
const _retired = '33333333-3333-4333-8333-333333333333';
const _unknown = '99999999-9999-4999-8999-999999999999';
const _title = '합성 도서 1 (테스트 전용)';

const _flipKey = Key('book_card_flip');
const _saveKey = Key('book_card_save');
const _removeKey = Key('book_card_remove');
const _closeKey = Key('book_card_close');
const _retryKey = Key('book_card_retry');
const _anotherKey = Key('book_card_another');
const _reasonKey = Key('book_card_reason');
const _noticeKey = Key('book_card_saved_notice');
const _loadingKey = Key('book_card_loading');
const _readKey = Key('book_card_read');
const _reasonDetailKey = Key('book_card_reason_detail');
const _reasonSheetKey = Key('book_card_reason_sheet');
const _reasonCloseKey = Key('book_card_reason_close');
const _reasonReadKey = Key('book_card_reason_read');

CatalogRepository _catalog() => LocalCatalogRepository(
  loader: () async =>
      File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
);

/// 읽기만 실패하는 카탈로그.
class _FailingCatalog implements CatalogRepository {
  _FailingCatalog(this.failure);

  final DomainFailure failure;
  int calls = 0;

  @override
  Future<Result<String>> catalogVersion() async => Failure(failure);

  @override
  Future<Result<List<Book>>> list() async => Failure(failure);

  @override
  Future<Result<Book>> getById(String id) async {
    calls++;
    return Failure(failure);
  }
}

class _Harness {
  _Harness(this.vm, this.shelf);

  final BookCardViewModel vm;
  final BookshelfRepository shelf;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  String bookId = _active,
  String? reasonText,
  bool reasonIsPersonalized = false,
  CatalogRepository? catalog,
  VoidCallback? onClose,
  VoidCallback? onRequestAnother,
  VoidCallback? onOpenReadingDesk,
  double textScale = 1,
  bool load = true,
  bool disableAnimations = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: child!,
      ),
      home: Scaffold(
        body: BookCardScreen(
          viewModel: vm,
          onClose: onClose,
          onRequestAnother: onRequestAnother,
          onOpenReadingDesk: onOpenReadingDesk,
        ),
      ),
    ),
  );
  if (load) {
    await vm.load();
    await tester.pumpAndSettle();
  }
  return _Harness(vm, shelf);
}

void main() {
  group('불러오는 중', () {
    testWidgets('책을 읽는 동안 진행 표시와 접근성 문구를 보인다', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, load: false);
      expect(find.byKey(_loadingKey), findsOneWidget);
      expect(find.bySemanticsLabel('책 카드를 불러오는 중'), findsOneWidget);
      expect(find.byKey(_retryKey), findsNothing);
      semantics.dispose();
    });
  });

  group('앞면(D01)', () {
    testWidgets('제목·저자·분야·감정 테마를 보인다', (tester) async {
      await _pump(tester);
      expect(find.text(_title), findsOneWidget);
      expect(find.textContaining('합성 저자'), findsOneWidget);
      expect(find.text('지친 하루 끝에'), findsOneWidget);
      expect(find.text('불안한 밤에'), findsOneWidget);
    });

    testWidgets('받은 맞춤 이유는 사서의 한 줄로 보인다', (tester) async {
      await _pump(
        tester,
        reasonText: '지친 하루 끝에 천천히 읽기 좋아요.',
        reasonIsPersonalized: true,
      );
      expect(find.byKey(_reasonKey), findsOneWidget);
      expect(find.text('사서의 한 줄'), findsOneWidget);
      expect(find.text('지친 하루 끝에 천천히 읽기 좋아요.'), findsOneWidget);
    });

    testWidgets('기본 이유는 맞춤처럼 표시하지 않는다', (tester) async {
      await _pump(tester, reasonText: '가볍게 펼쳐 보기 좋은 책이에요.');
      expect(find.byKey(_reasonKey), findsOneWidget);
      expect(find.text('가볍게 펼쳐 보기 좋은 책이에요.'), findsOneWidget);
      expect(find.text('사서의 한 줄'), findsNothing);
      expect(find.textContaining('맞춤'), findsNothing);
    });

    testWidgets('이유가 없으면 이유 영역을 그리지 않는다', (tester) async {
      await _pump(tester);
      expect(find.byKey(_reasonKey), findsNothing);
      expect(find.text('사서의 한 줄'), findsNothing);
    });
  });

  group('표지 없음(D09)', () {
    testWidgets('표지가 없으면 등록된 대체 표지와 안내 문구를 보인다', (tester) async {
      await _pump(tester);
      final images = tester
          .widgetList<Image>(find.byType(Image))
          .map((i) => i.image)
          .whereType<AssetImage>()
          .map((i) => i.assetName)
          .toList();
      expect(images, contains(AppAssets.substituteCoverFor(_active)));
      expect(find.text('표지 이미지는 준비 중이에요'), findsOneWidget);
    });
  });

  group('뒷면(D03)', () {
    testWidgets('뒤집으면 소개·키워드·서지 정보를 보이고 앞면으로 돌아온다', (tester) async {
      final h = await _pump(tester);
      await tester.tap(find.byKey(_flipKey));
      await tester.pumpAndSettle();
      expect(h.vm.isBackSide, isTrue);
      expect(find.text('실제 도서가 아닌 테스트용 소개문입니다.'), findsOneWidget);
      expect(find.text('위로'), findsOneWidget);
      expect(find.textContaining('합성 출판사'), findsOneWidget);

      await tester.tap(find.byKey(_flipKey));
      await tester.pumpAndSettle();
      expect(h.vm.isBackSide, isFalse);
      expect(find.text('실제 도서가 아닌 테스트용 소개문입니다.'), findsNothing);
    });

    testWidgets('동작 줄이기 설정에서도 뒤집힌다', (tester) async {
      final h = await _pump(tester, disableAnimations: true);
      await tester.tap(find.byKey(_flipKey));
      await tester.pump();
      expect(h.vm.isBackSide, isTrue);
      expect(find.text('실제 도서가 아닌 테스트용 소개문입니다.'), findsOneWidget);
    });
  });

  group('책장 보관', () {
    testWidgets('보관하면 책장에 담기고 알림과 빼기 버튼이 나온다', (tester) async {
      final h = await _pump(tester);
      expect(find.byKey(_saveKey), findsOneWidget);
      expect(find.byKey(_removeKey), findsNothing);

      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();
      final items = (await h.shelf.list()).valueOrNull!;
      expect(items.map((i) => i.bookId), [_active]);
      expect(find.byKey(_noticeKey), findsOneWidget);
      expect(find.byKey(_saveKey), findsNothing);
      expect(find.byKey(_removeKey), findsOneWidget);
    });

    testWidgets('알림은 닫을 수 있다', (tester) async {
      final h = await _pump(tester);
      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('book_card_notice_close')));
      await tester.pumpAndSettle();
      expect(h.vm.savedNotice, isFalse);
      expect(find.byKey(_noticeKey), findsNothing);
    });

    testWidgets('빼면 책장에서 사라진다', (tester) async {
      final h = await _pump(tester);
      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_removeKey));
      await tester.pumpAndSettle();
      expect((await h.shelf.list()).valueOrNull, isEmpty);
      expect(find.byKey(_saveKey), findsOneWidget);
    });

    testWidgets('보관할 수 없는 책에는 보관 버튼 대신 안내를 보인다', (tester) async {
      await _pump(tester, bookId: _retired);
      expect(find.byKey(_saveKey), findsNothing);
      expect(find.text('지금은 책장에 보관할 수 없는 책이에요'), findsOneWidget);
    });
  });

  group('읽기 실패', () {
    testWidgets('다시 시도할 수 있으면 문구와 버튼을 보이고 누르면 다시 읽는다', (tester) async {
      final catalog = _FailingCatalog(
        DomainFailure.of(DomainErrorCode.storageFailure),
      );
      await _pump(tester, catalog: catalog);
      expect(find.text('책 카드를 불러오지 못했어요'), findsOneWidget);
      expect(find.byKey(_retryKey), findsOneWidget);
      expect(find.byKey(_saveKey), findsNothing);

      await tester.tap(find.byKey(_retryKey));
      await tester.pumpAndSettle();
      expect(catalog.calls, 2);
    });

    testWidgets('없는 책이면 다시 시도 버튼 없이 안내만 보인다', (tester) async {
      await _pump(tester, bookId: _unknown);
      expect(find.text('책 카드를 불러오지 못했어요'), findsOneWidget);
      expect(find.byKey(_retryKey), findsNothing);
    });

    testWidgets('원인 코드·예외 문자열은 보이지 않는다', (tester) async {
      await _pump(
        tester,
        catalog: _FailingCatalog(
          DomainFailure.of(DomainErrorCode.networkUnavailable),
        ),
      );
      expect(find.textContaining('networkUnavailable'), findsNothing);
      expect(find.textContaining('DomainFailure'), findsNothing);
    });
  });

  group('닫기·다른 책·접근성', () {
    testWidgets('onClose가 있을 때만 닫기를 보이고 누르면 알린다', (tester) async {
      var closed = 0;
      await _pump(tester, onClose: () => closed++);
      await tester.tap(find.byKey(_closeKey));
      expect(closed, 1);
    });

    testWidgets('onClose·onRequestAnother가 없으면 그 버튼이 없다', (tester) async {
      await _pump(tester);
      expect(find.byKey(_closeKey), findsNothing);
      expect(find.byKey(_anotherKey), findsNothing);
    });

    testWidgets('다른 책 추천받기를 누르면 알린다', (tester) async {
      var asked = 0;
      await _pump(tester, onRequestAnother: () => asked++);
      await tester.ensureVisible(find.byKey(_anotherKey));
      await tester.tap(find.byKey(_anotherKey));
      expect(asked, 1);
    });

    testWidgets('글자를 2배로 키워도 넘침 오류 없이 앞뒤 면이 그려진다', (tester) async {
      await _pump(
        tester,
        textScale: 2,
        reasonText: '지친 하루 끝에 천천히 읽기 좋아요.',
        reasonIsPersonalized: true,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(_flipKey));
      await tester.tap(find.byKey(_flipKey));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('열람 책상으로 가기(D01·D03 → D05)', () {
    testWidgets('onOpenReadingDesk가 있으면 앞면에서 열람하기를 누를 수 있다', (tester) async {
      var opened = 0;
      await _pump(tester, onOpenReadingDesk: () => opened++);
      await tester.tap(find.byKey(_readKey));
      expect(opened, 1);
    });

    testWidgets('onOpenReadingDesk가 없으면 열람하기 버튼이 없다', (tester) async {
      await _pump(tester);
      expect(find.byKey(_readKey), findsNothing);
    });
  });

  group('추천 이유 확장(D04)', () {
    const reason = '잠깐 멈춰서 소중한 것들을 떠올리고 싶을 때 함께 읽어봐요.';

    testWidgets('이유가 있으면 뒷면에서 추천 이유 보기로 시트를 열고 닫는다', (tester) async {
      await _pump(tester, reasonText: reason, reasonIsPersonalized: true);
      expect(find.byKey(_reasonDetailKey), findsNothing, reason: '앞면에는 없다');
      await tester.tap(find.byKey(_flipKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_reasonDetailKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_reasonSheetKey), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(_reasonSheetKey),
          matching: find.text(reason),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(_reasonSheetKey),
          matching: find.text('사서의 한 줄'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(_reasonCloseKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_reasonSheetKey), findsNothing);
    });

    testWidgets('맞춤 이유가 아니면 책 소개 한 줄로 표시하고 맞춤처럼 보이지 않는다', (tester) async {
      await _pump(tester, reasonText: reason);
      await tester.tap(find.byKey(_flipKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_reasonDetailKey));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(_reasonSheetKey),
          matching: find.text('책 소개 한 줄'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(_reasonSheetKey),
          matching: find.text('사서의 한 줄'),
        ),
        findsNothing,
      );
    });

    testWidgets('이유가 없으면(직접 탐색) 추천 이유 보기 버튼이 없다', (tester) async {
      await _pump(tester);
      await tester.tap(find.byKey(_flipKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_reasonDetailKey), findsNothing);
    });

    testWidgets('시트에서 열람하기를 누르면 열람 책상으로 알린다', (tester) async {
      var opened = 0;
      await _pump(
        tester,
        reasonText: reason,
        onOpenReadingDesk: () => opened++,
      );
      await tester.tap(find.byKey(_flipKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_reasonDetailKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_reasonReadKey));
      expect(opened, 1);
    });

    testWidgets('긴 이유는 시트 안에서 스크롤되고 글자 2배에서도 넘치지 않는다', (tester) async {
      final long = List.filled(40, reason).join(' ');
      await _pump(tester, reasonText: long, textScale: 2);
      await tester.ensureVisible(find.byKey(_flipKey));
      await tester.tap(find.byKey(_flipKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(_reasonDetailKey));
      await tester.tap(find.byKey(_reasonDetailKey));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(_reasonCloseKey), findsOneWidget);
      await tester.drag(
        find.descendant(
          of: find.byKey(_reasonSheetKey),
          matching: find.byType(SingleChildScrollView),
        ),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
