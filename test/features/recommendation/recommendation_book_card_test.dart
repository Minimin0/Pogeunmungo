import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/features/recommendation/presentation/recommendation_page.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';

import '../../support/catalog_json.dart';

const _version = '2026.11.30-test';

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
}
