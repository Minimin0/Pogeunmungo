import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pogeunmungo/features/auth/presentation/auth_page.dart';
import 'package:pogeunmungo/features/recommendation/presentation/recommendation_page.dart';
import 'package:pogeunmungo/features/settings/presentation/settings_page.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';
import 'package:pogeunmungo/features/space/domain/world_viewport.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';
import 'package:pogeunmungo/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'local signed-in recommendation history survives login and isolates users',
    (tester) async {
      const localUrl = String.fromEnvironment('POGEUNMUNGO_SUPABASE_URL');
      expect(localUrl, 'http://127.0.0.1:55921');
      final suffix = Random.secure().nextInt(1 << 30).toRadixString(16);
      final emailA = 'phase11-a-$suffix@example.invalid';
      final emailB = 'phase11-b-$suffix@example.invalid';
      final password = 'Synthetic-$suffix';

      Future<void> signUp(String email) async {
        await tester.tap(find.text('회원가입하기'));
        await tester.pump();
        await tester.enterText(find.byType(TextField).at(0), email);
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
      }

      Future<void> enterShop() async {
        await tester.tap(find.byKey(const Key('entrance_enter')));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(SpaceView), findsOneWidget);
      }

      Future<void> openHistory() async {
        await tester.tap(find.byTooltip('설정'));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(SettingsPage), findsOneWidget);
        await tester.tap(find.text('추천 이력'));
        await tester.pump(const Duration(seconds: 2));
      }

      Future<void> signOutAndExit() async {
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
      }

      await app.main();
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byKey(const Key('entrance_login')));
      await tester.pump(const Duration(seconds: 1));
      if (find.text('로그인되어 있어요.').evaluate().isNotEmpty) {
        await tester.tap(find.text('로그아웃'));
        await tester.pump(const Duration(seconds: 1));
      }
      await signUp(emailA);
      await enterShop();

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
      for (final choice in ['이야기 나누기', '지친 하루 끝에', '공감과 위로']) {
        await tester.tap(find.text(choice));
        await tester.pump(const Duration(seconds: 2));
      }
      await tester.ensureVisible(find.text('에세이'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('에세이'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(RecommendationPage), findsOneWidget);
      String shownTitle() => tester
          .widget<Text>(
            find
                .descendant(
                  of: find.byKey(const Key('recommendation_book_card')),
                  matching: find.byType(Text),
                )
                .first,
          )
          .data!;
      final firstTitle = shownTitle();
      await tester.tap(find.text('다른 책 보기'));
      await tester.pump(const Duration(seconds: 2));
      final secondTitle = shownTitle();
      expect(secondTitle, isNot(firstTitle));
      await tester.tap(find.text('이 책 수락하기'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('수락됨'), findsOneWidget);
      await tester.tap(find.text('서점으로 돌아가기'));
      await tester.pump(const Duration(seconds: 1));
      await openHistory();
      expect(find.text(firstTitle), findsOneWidget);
      expect(find.text(secondTitle), findsOneWidget);
      expect(find.text('거절'), findsOneWidget);
      expect(find.text('수락'), findsOneWidget);
      expect(find.text('추천 이력은 계정에 저장되며 개인 책장과 별개예요.'), findsOneWidget);
      await signOutAndExit();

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
      await enterShop();
      await openHistory();
      expect(find.text(firstTitle), findsOneWidget);
      expect(find.text(secondTitle), findsOneWidget);
      await signOutAndExit();

      await tester.tap(find.byKey(const Key('entrance_login')));
      await tester.pump(const Duration(seconds: 1));
      await signUp(emailB);
      await enterShop();
      await openHistory();
      expect(find.text('저장된 추천 이력이 없어요.'), findsOneWidget);
      expect(find.text(firstTitle), findsNothing);
      expect(find.text(secondTitle), findsNothing);
    },
  );
}
