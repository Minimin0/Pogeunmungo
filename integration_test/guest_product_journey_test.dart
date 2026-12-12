import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pogeunmungo/features/book_card/presentation/book_card_screen.dart';
import 'package:pogeunmungo/features/bookshelf/presentation/bookshelf_screen.dart';
import 'package:pogeunmungo/features/reading_desk/presentation/reading_desk_screen.dart';
import 'package:pogeunmungo/features/recommendation/presentation/recommendation_page.dart';
import 'package:pogeunmungo/features/rest/presentation/my_room_page.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';
import 'package:pogeunmungo/features/space/domain/world_viewport.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';
import 'package:pogeunmungo/main.dart' as app;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> capture(String screen) async {
    final bytes = await binding.takeScreenshot(screen);
    await File('${Directory.systemTemp.path}/pogeunmungo_05_$screen.png')
        .writeAsBytes(bytes);
  }

  Future<void> finishLine(WidgetTester tester) async {
    final skip = find.text('문장 바로 보기');
    if (skip.evaluate().isEmpty) return;
    await tester.tap(skip);
    await tester.pump();
    expect(skip, findsNothing);
  }

  testWidgets('guest enters, talks to Mongle, accepts a book and rests', (
    tester,
  ) async {
    await app.main();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('entrance_enter')), findsOneWidget);

    await tester.tap(find.byKey(const Key('entrance_enter')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SpaceView), findsOneWidget);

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
    expect(
      space.viewModel.nearbyInteractionId,
      'librarianCounter',
      reason: 'Stopped at ${space.viewModel.position}',
    );
    await tester.tap(find.byKey(const Key('space_interact_button')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('몽글 사서'), findsOneWidget);

    await finishLine(tester);
    await tester.tap(find.text('이야기 시작하기'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('이야기 나누기'), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('어서 오세요,\n오늘은 어떻게 보내고 싶나요?'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    await capture('C01_purpose');

    for (final choice in ['이야기 나누기', '지친 하루 끝에', '공감과 위로']) {
      await finishLine(tester);
      await tester.tap(find.text(choice));
      await tester.pump(const Duration(seconds: 2));
    }
    expect(find.text('상관없어요'), findsOneWidget);
    await finishLine(tester);
    expect(find.text('마음이 가는 책 종류가 있나요? 정하지 않아도 괜찮아요.'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('librarian_visible_text'))).data,
      '마음이 가는 책 종류가 있나요? 정하지 않아도 괜찮아요.',
    );
    await Future<void>.delayed(const Duration(seconds: 8));
    await capture('C07_genre_revealed');
    await tester.ensureVisible(find.text('에세이'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('에세이'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(RecommendationPage), findsOneWidget);
    expect(find.byKey(const Key('recommendation_book_card')), findsOneWidget);
    await capture('C08_genre_first');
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
    await tester.pumpAndSettle();
    expect(shownTitle(), isNot(firstTitle));
    await capture('C08_retry');
    await tester.tap(find.byKey(const Key('recommendation_open_card')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(BookCardScreen), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await capture('D01_book_card');
    await tester.ensureVisible(find.byKey(const Key('book_card_read')));
    await tester.tap(find.byKey(const Key('book_card_read')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ReadingDeskScreen), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await capture('D05_reading_desk');
    await tester.tap(find.byKey(const Key('reading_desk_back')));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('book_card_close')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(RecommendationPage), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await capture('C08_recommendation');

    await tester.tap(find.text('이 책 수락하기'));
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('수락됨'), findsOneWidget);
    await tester.tap(find.text('휴식 공간으로 가기'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MyRoomPage), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(MyRoomPage)))
        .removeCurrentSnackBar();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await capture('F01_rest');
    await tester.tap(find.byKey(const Key('my_room_timer')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('휴식 타이머가 꺼져 있어요.'), findsOneWidget);
    await tester.ensureVisible(find.text('타이머 시작'));
    await tester.tap(find.text('타이머 시작'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('타이머 취소'), findsOneWidget);
    await tester.ensureVisible(find.text('타이머 취소'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('타이머 취소'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('휴식 타이머가 꺼져 있어요.'), findsOneWidget);

    await tester.tap(find.text('닫기'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('my_room_back')));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('서점으로 돌아가기'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SpaceView), findsOneWidget);
    await tester.tap(find.byKey(const Key('space_menu_toggle')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('space_menu_myBookshelf')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(BookshelfScreen), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await capture('J01_bookshelf');
  });

  testWidgets('quick book keeps its short path without a genre question', (
    tester,
  ) async {
    await app.main();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('entrance_enter')));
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
    await finishLine(tester);
    await tester.tap(find.text('이야기 시작하기'));
    await tester.pump(const Duration(seconds: 2));
    await finishLine(tester);
    await tester.tap(find.text('책 한 권 만나기'));
    await tester.pump(const Duration(seconds: 2));
    await finishLine(tester);
    expect(find.text('상관없어요'), findsNothing);
    await tester.tap(find.text('공감과 위로'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(RecommendationPage), findsOneWidget);
    expect(find.byKey(const Key('recommendation_book_card')), findsOneWidget);
    await capture('C08_quick');
  });
}
