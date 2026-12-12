import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pogeunmungo/features/auth/presentation/auth_page.dart';
import 'package:pogeunmungo/features/settings/presentation/settings_page.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';
import 'package:pogeunmungo/features/space/domain/world_viewport.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';
import 'package:pogeunmungo/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'synthetic account saves a consented conversation and signs out',
    (tester) async {
      const localUrl = String.fromEnvironment('POGEUNMUNGO_SUPABASE_URL');
      expect(localUrl, 'http://127.0.0.1:55921');
      final suffix = Random.secure().nextInt(1 << 30).toRadixString(16);
      final emailA = 'phase07-a-$suffix@example.invalid';
      final emailB = 'phase07-b-$suffix@example.invalid';
      final password = 'Synthetic-$suffix';
      await app.main();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byKey(const Key('entrance_login')));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AuthPage), findsOneWidget);
      if (find.text('로그인되어 있어요.').evaluate().isNotEmpty) {
        await tester.tap(find.text('로그아웃'));
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.tap(find.text('회원가입하기'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).at(0), emailA);
      await tester.enterText(find.byType(TextField).at(1), password);
      await tester.tap(find.text('회원가입'));
      for (
        var i = 0;
        i < 20 && find.byType(AuthPage).evaluate().isNotEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(
        find.byType(AuthPage),
        findsNothing,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((widget) => widget.data)
            .whereType<String>()
            .where((value) => value.length < 100)
            .join(' | '),
      );

      await tester.tap(find.byKey(const Key('entrance_enter')));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SpaceView), findsOneWidget);
      await tester.tap(find.byTooltip('설정'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SettingsPage), findsOneWidget);
      await tester.tap(find.text('대화 저장 동의'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump(const Duration(seconds: 2));
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.tap(find.byType(BackButton));
      await tester.pump(const Duration(seconds: 1));

      final space = tester.widget<SpaceView>(find.byType(SpaceView));
      final viewport = WorldViewport.following(
        worldSize: space.viewModel.movement.layout.worldSize,
        viewportSize: tester.getSize(find.byType(SpaceView)),
        focus: space.viewModel.position,
        zoom: space.cameraZoom,
      );
      final destination = viewport.worldToScreen(const WorldPoint(195, 515));
      await tester.tapAt(
        tester.getTopLeft(find.byType(SpaceView)) +
            Offset(destination.dx, destination.dy),
      );
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.tap(find.byKey(const Key('space_interact_button')));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('이야기 시작하기'));
      await tester.pump(const Duration(seconds: 2));
      await tester.scrollUntilVisible(
        find.text('대화 끝내기'),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('대화 끝내기'));
      await tester.pump(const Duration(seconds: 1));
      await tester.scrollUntilVisible(
        find.text('이 대화 저장'),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('이 대화 저장'), findsOneWidget);
      await tester.tap(find.text('이 대화 저장'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('대화가 저장됐어요.'), findsOneWidget);
      await tester.tap(find.text('서점으로 돌아가기'));
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.byTooltip('설정'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('대화 기록'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('저장된 대화 보기'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.tap(find.text('개인정보 및 계정'));
      await tester.pump();
      await tester.tap(find.text('로그아웃'));
      await tester.pump();
      await tester.tap(find.text('로그아웃'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('게스트 · 기록은 이 기기 세션에만 남아요.'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('space_menu_toggle')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('space_menu_exit')));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('entrance_login')));
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(find.byType(TextField).at(0), emailA);
      await tester.enterText(find.byType(TextField).at(1), password);
      await tester.tap(find.text('로그인'));
      for (
        var i = 0;
        i < 20 && find.byType(AuthPage).evaluate().isNotEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(find.byType(AuthPage), findsNothing);
      await tester.tap(find.byKey(const Key('entrance_enter')));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byTooltip('설정'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('대화 기록'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('저장된 대화 보기'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.tap(find.text('개인정보 및 계정'));
      await tester.pump();
      await tester.tap(find.text('로그아웃'));
      await tester.pump();
      await tester.tap(find.text('로그아웃'));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byType(BackButton));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('space_menu_toggle')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('space_menu_exit')));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('entrance_login')));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('회원가입하기'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).at(0), emailB);
      await tester.enterText(find.byType(TextField).at(1), password);
      await tester.tap(find.text('회원가입'));
      for (
        var i = 0;
        i < 20 && find.byType(AuthPage).evaluate().isNotEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(find.byType(AuthPage), findsNothing);
      await tester.tap(find.byKey(const Key('entrance_enter')));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byTooltip('설정'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('대화 기록'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('저장된 대화가 없어요.'), findsOneWidget);
    },
  );
}
