import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/pogeunmungo_app.dart';
import 'package:pogeunmungo/app/routes.dart';
import 'package:pogeunmungo/features/space/space_page.dart';
import 'package:pogeunmungo/shared/app_status.dart';
import 'package:pogeunmungo/shared/feature_placeholder.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';

void main() {
  testWidgets('legacy space menu routes still open their screens', (
    tester,
  ) async {
    for (final label in ['사서 대화', '도서 추천', '휴식', '설정', '선택적 로그인']) {
      await tester.pumpWidget(
        MaterialApp(
          home: const SpacePage(),
          routes: {
            for (final route in [
              AppRoutes.librarian,
              AppRoutes.recommendation,
              AppRoutes.rest,
              AppRoutes.settings,
              AppRoutes.auth,
            ])
              route: (_) => FeaturePlaceholder(title: route),
          },
        ),
      );
      expect(find.text('기능 연결 확인'), findsOneWidget);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('준비 중입니다'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('기능 연결 확인'), findsOneWidget);
    }
  });

  testWidgets('guest enters shop, visits librarian and rest, then exits', (
    tester,
  ) async {
    await tester.pumpWidget(const PogeunmungoApp());
    expect(find.text('서점에 들어가기'), findsOneWidget);
    await tester.tap(find.text('서점에 들어가기'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SpaceView), findsOneWidget);

    await tester.tap(find.byKey(const Key('space_menu_toggle')));
    await tester.pump();
    await tester.tap(find.text('몽글과 이야기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('몽글 사서'), findsOneWidget);
    await tester.tap(find.byTooltip('대화 닫기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SpaceView), findsOneWidget);

    await tester.tap(find.byKey(const Key('space_menu_toggle')));
    await tester.pump();
    await tester.tap(find.text('나만의 방'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('나만의 방'), findsOneWidget);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('space_menu_toggle')));
    await tester.pump();
    await tester.tap(find.text('퇴장'));
    await tester.pump();
    expect(find.text('서점에 들어가기'), findsOneWidget);
    await tester.tap(find.text('서점에 들어가기'));
    await tester.pump();
    expect(find.byType(SpaceView), findsOneWidget);
  });

  testWidgets('loading, error and empty states render and retry', (
    tester,
  ) async {
    var retried = false;
    for (final status in [
      const AppStatus.loading(),
      AppStatus.error(onRetry: () => retried = true),
      const AppStatus.empty(),
    ]) {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: status)));
      expect(find.byType(AppStatus), findsOneWidget);
      if (status.kind == AppStatusKind.loading) {
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      }
      if (status.kind == AppStatusKind.error) {
        await tester.tap(find.text('다시 시도'));
        expect(retried, isTrue);
      }
    }
  });

  testWidgets('unknown route shows recoverable error', (tester) async {
    await tester.pumpWidget(const PogeunmungoApp());
    final context = tester.element(find.text('서점에 들어가기'));
    Navigator.of(context).pushNamed('/missing');
    await tester.pumpAndSettle();
    expect(find.text('화면을 찾을 수 없습니다'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('서점에 들어가기'), findsOneWidget);
  });
}
