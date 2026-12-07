import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/app_services.dart';
import 'package:pogeunmungo/app/theme.dart';
import 'package:pogeunmungo/features/recommendation/presentation/recommendation_page.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';

const _sizes = [Size(320, 568), Size(390, 844), Size(844, 390)];
const _scales = [1.0, 2.0, 3.0];

Widget _app(Widget home, double scale) => MaterialApp(
  theme: AppTheme.light,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: home,
);

void main() {
  for (final size in _sizes) {
    for (final scale in _scales) {
      testWidgets('실제 카탈로그 추천 화면이 $size / 글자 $scale배에서 넘치지 않는다', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final services = AppServices.local();
        addTearDown(services.dispose);
        final books = await tester.runAsync(services.catalog.list);
        final version = await tester.runAsync(services.catalog.catalogVersion);

        await tester.pumpWidget(
          _app(
            RecommendationPage(
              books: books!.valueOrNull!,
              catalogVersion: version!.valueOrNull!,
              theme: EmotionTheme.tiredDay,
              restGoal: RestGoal.comfort,
              onRest: () {},
              onReturnToShop: () {},
              onOpenBookCard: (_) {},
            ),
            scale,
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        // 큰 글자에서도 책 카드 열기 버튼까지 스크롤로 닿을 수 있어야 한다.
        await tester.scrollUntilVisible(
          find.byKey(const Key('recommendation_open_card')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.byKey(const Key('recommendation_open_card')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
