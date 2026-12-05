import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/features/recommendation/data/memory_recommendation_history.dart';
import 'package:pogeunmungo/features/recommendation/presentation/another_book_request.dart';
import 'package:pogeunmungo/features/recommendation/presentation/recommendation_page.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

import '../../support/catalog_json.dart';

const _version = '2026.11.30-test';

class _UnusedCatalog implements CatalogRepository {
  @override
  Future<Result<String>> catalogVersion() => throw UnimplementedError();
  @override
  Future<Result<List<Book>>> list() => throw UnimplementedError();
  @override
  Future<Result<Book>> getById(String id) => throw UnimplementedError();
}

class _PendingHistory extends MemoryRecommendationHistory {
  _PendingHistory() : super(catalog: _UnusedCatalog());

  final responses = <Completer<Result<void>>>[];
  bool throwOffer = false;

  @override
  Future<Result<void>> recordOffer({
    required Book book,
    required String catalogVersion,
    required String requestId,
  }) async {
    if (throwOffer) throw StateError('synthetic network detail');
    return const Success(null);
  }

  @override
  Future<Result<void>> respond(String id, RecommendationResponse response) {
    final pending = Completer<Result<void>>();
    responses.add(pending);
    return pending.future;
  }
}

Future<void> _pump(
  WidgetTester tester, {
  ValueChanged<BookCardArgs>? onOpenBookCard,
}) => tester.pumpWidget(
  MaterialApp(
    home: RecommendationPage(
      books: [Book.fromJson(validBookJson())],
      catalogVersion: _version,
      theme: EmotionTheme.tiredDay,
      restGoal: RestGoal.comfort,
      onRest: () {},
      onReturnToShop: () {},
      onOpenBookCard: onOpenBookCard,
    ),
  ),
);

void main() {
  testWidgets('콜백이 없으면 책 카드 열기 버튼이 없다', (tester) async {
    await _pump(tester);
    expect(find.byKey(const Key('recommendation_open_card')), findsNothing);
  });

  testWidgets('버튼을 누르면 추천 이유가 담긴 책 카드 인자를 넘긴다', (tester) async {
    final opened = <BookCardArgs>[];
    await _pump(tester, onOpenBookCard: opened.add);

    await tester.tap(find.byKey(const Key('recommendation_open_card')));

    final expected = BookCardArgs.forRecommendation(
      book: Book.fromJson(validBookJson()),
      currentCatalogVersion: _version,
      theme: EmotionTheme.tiredDay,
      restGoal: RestGoal.comfort,
    ).valueOrNull;
    expect(opened, [expected]);
    expect(opened.single.reasonText, '지친 하루 끝에 천천히 읽기 좋아요.');
  });

  testWidgets('추천 카드에 개발용 표시를 붙이지 않는다', (tester) async {
    await _pump(tester);
    expect(find.text('테스트 도서 A'), findsOneWidget);
    expect(find.text('개발용 합성 도서'), findsNothing);
    expect(find.textContaining('개발용'), findsNothing);
  });

  testWidgets('수락 대기 중 재추천 신호를 무시하고 실패 후 다시 시도할 수 있다', (tester) async {
    final history = _PendingHistory();
    final another = AnotherBookRequest();
    await tester.pumpWidget(
      MaterialApp(
        home: RecommendationPage(
          books: [Book.fromJson(validBookJson())],
          catalogVersion: _version,
          theme: EmotionTheme.tiredDay,
          restGoal: RestGoal.comfort,
          onRest: () {},
          onReturnToShop: () {},
          history: history,
          anotherBook: another,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('이 책 수락하기'));
    await tester.pump();
    expect(history.responses, hasLength(1));
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, '다른 책 보기'))
          .onPressed,
      isNull,
    );
    another.request();
    await tester.pump();
    expect(history.responses, hasLength(1));
    expect(find.byKey(const Key('recommendation_book_card')), findsOneWidget);

    history.responses.single.complete(
      Failure(DomainFailure.of(DomainErrorCode.storageFailure)),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('recommendation_book_card')), findsOneWidget);
    expect(find.text('이 책 수락하기'), findsOneWidget);
    await tester.tap(find.text('이 책 수락하기'));
    await tester.pump();
    expect(history.responses, hasLength(2));
    history.responses.last.complete(const Success(null));
    await tester.pump();
    await tester.pump();
    expect(find.text('수락됨'), findsOneWidget);
    history.dispose();
    another.dispose();
  });

  testWidgets('추천 기록 오류는 서버 원문을 숨기고 재시도한다', (tester) async {
    final history = _PendingHistory()..throwOffer = true;
    await tester.pumpWidget(
      MaterialApp(
        home: RecommendationPage(
          books: [Book.fromJson(validBookJson())],
          catalogVersion: _version,
          theme: EmotionTheme.tiredDay,
          restGoal: RestGoal.comfort,
          onRest: () {},
          onReturnToShop: () {},
          history: history,
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('synthetic network detail'), findsNothing);
    expect(find.text('다시 시도'), findsOneWidget);
    history.throwOffer = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pump();
    expect(find.byKey(const Key('recommendation_book_card')), findsOneWidget);
    history.dispose();
  });
}
