import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/app_services.dart';
import 'package:pogeunmungo/app/pogeunmungo_app.dart';
import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/app/routes.dart';
import 'package:pogeunmungo/features/audio/domain/scene_audio.dart';
import 'package:pogeunmungo/features/bookshelf/data/memory_bookshelf_repository.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/rest/presentation/my_room_page.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';

const _first = '11111111-1111-4111-8111-111111111111';
const _firstTitle = '합성 도서 1 (테스트 전용)';

AppServices _services() {
  final catalog = LocalCatalogRepository(
    loader: () async =>
        File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
  );
  return AppServices(
    catalog: catalog,
    shelf: MemoryBookshelfRepository(
      catalog: catalog,
      userChanges: const Stream<String?>.empty(),
    ),
  );
}

Future<NavigatorState> _open(
  WidgetTester tester,
  String route, {
  Object? arguments,
  AppServices? services,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(PogeunmungoApp(services: services ?? _services()));
  await tester.tap(find.text('서점에 들어가기'));
  await tester.pump(const Duration(milliseconds: 400));
  final navigator = Navigator.of(tester.element(find.byType(SpaceView)));
  navigator.pushNamed(route, arguments: arguments);
  await tester.pumpAndSettle();
  return navigator;
}

void main() {
  _recommendationFlowTests();
  testWidgets('도서 검색 경로는 검색 화면을 열고 책을 누르면 책 카드로 간다', (tester) async {
    await _open(tester, AppRoutes.bookSearch);
    expect(find.byKey(const Key('catalog_search_field')), findsOneWidget);
    expect(find.text(_firstTitle), findsOneWidget);

    await tester.tap(find.text(_firstTitle));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('book_card_save')), findsOneWidget);

    await tester.tap(find.byKey(const Key('book_card_close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog_search_field')), findsOneWidget);
  });

  testWidgets('검색 화면 닫기는 이전 화면으로 돌아간다', (tester) async {
    await _open(tester, AppRoutes.bookSearch);
    await tester.tap(find.byKey(const Key('catalog_close')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SpaceView), findsOneWidget);
  });

  testWidgets('감정 서가 경로도 테마로 책을 고르는 화면을 연다', (tester) async {
    await _open(tester, AppRoutes.emotionShelf);
    expect(find.byKey(const Key('catalog_theme_all')), findsOneWidget);
    expect(find.text(_firstTitle), findsOneWidget);
  });

  testWidgets('책 카드 경로는 인자의 책을 보여 준다', (tester) async {
    await _open(
      tester,
      AppRoutes.bookCard,
      arguments: BookCardArgs(bookId: _first),
    );
    expect(find.text(_firstTitle), findsOneWidget);
    expect(find.byKey(const Key('book_card_save')), findsOneWidget);
  });

  testWidgets('빈 책장에서 책 찾으러 가기를 누르면 검색 화면으로 간다', (tester) async {
    await _open(tester, AppRoutes.bookshelf);
    expect(find.byKey(const Key('bookshelf_empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('bookshelf_find')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog_search_field')), findsOneWidget);
  });

  testWidgets('카드에서 보관한 책이 책장에 나타나고 카드에서 빼면 책장이 갱신된다', (tester) async {
    await _open(tester, AppRoutes.bookSearch);
    await tester.tap(find.text(_firstTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book_card_save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book_card_close')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_close')));
    await tester.pump(const Duration(milliseconds: 400));

    final navigator = Navigator.of(tester.element(find.byType(SpaceView)));
    navigator.pushNamed(AppRoutes.bookshelf);
    await tester.pumpAndSettle();
    expect(find.text(_firstTitle), findsOneWidget);

    await tester.tap(find.text(_firstTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book_card_remove')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book_card_close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bookshelf_empty')), findsOneWidget);
  });

  testWidgets('책 카드의 다른 책 추천받기는 검색 화면으로 간다(D03 → E01)', (tester) async {
    await _open(
      tester,
      AppRoutes.bookCard,
      arguments: BookCardArgs(bookId: _first),
    );
    await tester.tap(find.byKey(const Key('book_card_another')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog_search_field')), findsOneWidget);
  });

  testWidgets('검색에서 연 카드의 다른 책은 쌓지 않고 그 검색으로 돌아간다', (tester) async {
    final navigator = await _open(tester, AppRoutes.bookSearch);
    await tester.tap(find.text(_firstTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book_card_another')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog_search_field')), findsOneWidget);
    var depth = 0;
    navigator.popUntil((route) {
      depth++;
      return route.isFirst;
    });
    expect(depth, 2, reason: '서점 메인 + 검색 한 장만 쌓여야 한다');
  });

  testWidgets('서점 메인에서 책 찾기와 감정 서가로 갈 수 있다(B01 → E01, E03)', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(PogeunmungoApp(services: _services()));
    await tester.tap(find.text('서점에 들어가기'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('포근문고'), findsOneWidget);
    expect(find.byTooltip('설정'), findsOneWidget);
    await tester.tap(find.text('책 찾기'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog_search_field')), findsOneWidget);
    await tester.tap(find.byKey(const Key('catalog_close')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('space_menu_toggle')));
    await tester.pump();
    await tester.tap(find.text('감정 서가'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog_theme_all')), findsOneWidget);
  });

  testWidgets('서점 몽글은 승인된 프레임으로 깜빡인 뒤 눈을 뜬다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(PogeunmungoApp(services: _services()));
    await tester.tap(find.text('서점에 들어가기'));
    await tester.pump(const Duration(milliseconds: 400));

    const blink = ValueKey(
      'assets/images/characters/animation/frames/mongle/expression_blink/00.png',
    );
    const open = ValueKey(
      'assets/images/characters/animation/frames/mongle/idle/00.png',
    );
    String sceneAsset() =>
        (tester.widget<Image>(find.byKey(open)).image as AssetImage).assetName;
    expect(sceneAsset(), open.value);
    var blinkSeen = false;
    for (var i = 0; i < 35; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (sceneAsset() == blink.value) {
        blinkSeen = true;
        break;
      }
    }
    expect(blinkSeen, isTrue);
    expect(tester.widget<Image>(find.byKey(open)).gaplessPlayback, isTrue);
    expect(
      find.ancestor(
        of: find.byKey(open),
        matching: find.byType(AnimatedSwitcher),
      ),
      findsNothing,
    );
    for (var i = 0; i < 12 && sceneAsset() == blink.value; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(sceneAsset(), open.value);
  });

  testWidgets('책 카드의 열람하기는 열람 책상(D05)을 열고 일어나기는 카드로 돌아간다', (tester) async {
    await _open(
      tester,
      AppRoutes.bookCard,
      arguments: BookCardArgs(bookId: _first),
    );
    await tester.tap(find.byKey(const Key('book_card_read')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reading_desk_save')), findsOneWidget);
    expect(find.text(_firstTitle), findsOneWidget);

    await tester.tap(find.byKey(const Key('reading_desk_back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('book_card_save')), findsOneWidget);
  });

  testWidgets('열람 책상에서 서점으로 돌아가면 서점 메인으로 간다(D05 → B09)', (tester) async {
    await _open(
      tester,
      AppRoutes.readingDesk,
      arguments: BookCardArgs(bookId: _first),
    );
    await tester.ensureVisible(find.byKey(const Key('reading_desk_return')));
    await tester.tap(find.byKey(const Key('reading_desk_return')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SpaceView), findsOneWidget);
  });

  testWidgets('열람 책상의 휴식은 실제 휴식 화면을 열고 공유 오디오를 쓴다', (tester) async {
    final services = _services();
    await _open(
      tester,
      AppRoutes.readingDesk,
      arguments: BookCardArgs(bookId: _first),
      services: services,
    );
    await tester.tap(find.byKey(const Key('reading_desk_rest')));
    await tester.pumpAndSettle();
    expect(find.text('준비 중입니다'), findsNothing, reason: '자리표시자가 아니다');
    expect(find.text('나만의 방'), findsOneWidget);
    final page = tester.widget<MyRoomPage>(find.byType(MyRoomPage));
    expect(page.audio, same(services.audio), reason: '앱 공유 AudioController');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reading_desk_another')), findsOneWidget);
    await tester.tap(find.byKey(const Key('reading_desk_another')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('catalog_search_field')), findsOneWidget);
  });

  testWidgets('휴식을 다녀오면 켜져 있던 장면 음악이 되돌아온다', (tester) async {
    final services = _services();
    await _open(
      tester,
      AppRoutes.readingDesk,
      arguments: BookCardArgs(bookId: _first),
      services: services,
    );
    final scene = services.sceneAudio;
    unawaited(scene.enter(AudioScene.shop));
    expect(scene.current, AudioScene.shop);

    await tester.tap(find.byKey(const Key('reading_desk_rest')));
    await tester.pumpAndSettle();
    expect(scene.current, isNull, reason: '휴식 화면이 음악 채널을 쓴다');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump();
    expect(scene.current, AudioScene.shop, reason: '화면이 사라진 뒤 되돌린다');
  });

  testWidgets('선택한 책 없이 열람 공간에 들어가면 검색으로 간다(B07 책 없음 → E01)', (tester) async {
    await _open(tester, AppRoutes.readingDesk);
    expect(find.byKey(const Key('catalog_search_field')), findsOneWidget);
  });

  testWidgets('번들 카탈로그의 검수된 15권을 공개 목록으로 내보낸다', (tester) async {
    final services = AppServices.local();
    addTearDown(services.dispose);
    final result = await tester.runAsync(services.catalog.list);
    expect(result!.valueOrNull, hasLength(15));
    final version = await tester.runAsync(services.catalog.catalogVersion);
    expect(version!.valueOrNull, isNotEmpty);
  });
}

void _recommendationFlowTests() {
  testWidgets('추천에서 연 책 카드는 추천 이유를 보이고 다른 책은 추천으로 돌아간다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = _services();
    final args = BookCardArgs.forRecommendation(
      book: (await services.catalog.getById(_first)).valueOrNull!,
      currentCatalogVersion: (await services.catalog.getById(_first))
          .valueOrNull!
          .catalogVersion,
    ).valueOrNull!;
    await tester.pumpWidget(PogeunmungoApp(services: services));
    await tester.tap(find.text('서점에 들어가기'));
    await tester.pump(const Duration(milliseconds: 400));
    final navigator = Navigator.of(tester.element(find.byType(SpaceView)));
    navigator.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.recommendation),
        builder: (_) => const Scaffold(body: Text('추천 화면 표식')),
      ),
    );
    await tester.pumpAndSettle();
    navigator.pushNamed(AppRoutes.bookCard, arguments: args);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('book_card_save')), findsOneWidget);
    expect(find.byKey(const Key('book_card_reason')), findsOneWidget);
    await tester.tap(find.byKey(const Key('book_card_another')));
    await tester.pumpAndSettle();

    expect(find.text('추천 화면 표식'), findsOneWidget);
    expect(find.byKey(const Key('catalog_search_field')), findsNothing);
  });
}
