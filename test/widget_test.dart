import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/pogeunmungo_app.dart';
import 'package:pogeunmungo/shared/app_status.dart';

void main() {
  testWidgets('guest reaches every feature and returns to space', (
    tester,
  ) async {
    for (final label in ['사서 대화', '도서 추천', '나만의 책장', '휴식', '선택적 로그인']) {
      await tester.pumpWidget(const PogeunmungoApp());
      expect(find.text('기능 연결 확인'), findsOneWidget);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('준비 중입니다'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('기능 연결 확인'), findsOneWidget);
    }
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
    final context = tester.element(find.text('기능 연결 확인'));
    Navigator.of(context).pushNamed('/missing');
    await tester.pumpAndSettle();
    expect(find.text('화면을 찾을 수 없습니다'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('기능 연결 확인'), findsOneWidget);
  });
}
