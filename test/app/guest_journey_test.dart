import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/app_services.dart';
import 'package:pogeunmungo/app/pogeunmungo_app.dart';
import 'package:pogeunmungo/features/bookshelf/data/memory_bookshelf_repository.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/recommendation/data/debug_catalog.dart';
import 'package:pogeunmungo/features/recommendation/presentation/recommendation_page.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';
import 'package:pogeunmungo/features/together/presentation/together_page.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';
import 'package:pogeunmungo/features/space/domain/world_viewport.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';

AppServices _services({String? json}) {
  final catalog = LocalCatalogRepository(
    loader: () async =>
        json ?? File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
  );
  return AppServices(
    catalog: catalog,
    shelf: MemoryBookshelfRepository(
      catalog: catalog,
      userChanges: const Stream<String?>.empty(),
    ),
  );
}

Future<void> _walkToRecommendation(
  WidgetTester tester,
  AppServices services,
) async {
  await tester.pumpWidget(PogeunmungoApp(services: services));
  await tester.tap(find.byKey(const Key('entrance_enter')));
  await tester.pump();
  expect(find.byType(SpaceView), findsOneWidget);
  expect(find.byKey(const Key('space_character')), findsOneWidget);

  final space = tester.widget<SpaceView>(find.byType(SpaceView));
  // 서점 공간은 캐릭터를 따라가는 카메라로 확대돼 있다. 같은 변환으로 좌표를 구한다.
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
  for (var i = 0; i < 35; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(space.viewModel.nearbyInteractionId, 'librarianCounter');
  await tester.tap(find.byKey(const Key('space_interact_button')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(seconds: 3));
  expect(find.text('몽글 사서'), findsOneWidget);

  for (final choice in ['이야기 시작하기', '이야기 나누기', '지친 하루 끝에']) {
    await tester.tap(find.text(choice));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
  }
  await tester.tap(find.text('공감과 위로'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
  await tester.ensureVisible(find.text('상관없어요'));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.text('상관없어요'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  testWidgets('guest walks from entrance through librarian, book and rest', (
    tester,
  ) async {
    final services = _services();
    addTearDown(services.dispose);
    await _walkToRecommendation(tester, services);
    expect(find.byType(RecommendationPage), findsOneWidget);
    expect(find.byKey(const Key('recommendation_book_card')), findsOneWidget);
    expect(find.text('합성 도서 1 (테스트 전용)'), findsOneWidget);
    expect(find.text('지친 하루 끝에 천천히 읽기 좋아요.'), findsOneWidget);
    expect(find.text('합성 도서: 쉬어가는 페이지'), findsNothing);
    expect(find.text('합성 도서 4 (초안, 테스트 전용)'), findsNothing);

    await tester.tap(find.text('휴식 공간으로 가기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('나만의 방'), findsOneWidget);
    expect(find.text('LP를 골라 보세요'), findsOneWidget);

    await tester.tap(find.byKey(const Key('my_room_back')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('서점으로 돌아가기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SpaceView), findsOneWidget);
  });

  testWidgets('서점 왼쪽 아래 접근 영역에서 함께 듣는 방에 들어갔다 돌아온다', (tester) async {
    final services = _services();
    addTearDown(services.dispose);
    await tester.pumpWidget(PogeunmungoApp(services: services));
    await tester.tap(find.byKey(const Key('entrance_enter')));
    await tester.pump();
    final space = tester.widget<SpaceView>(find.byType(SpaceView));
    final viewport = WorldViewport.following(
      worldSize: space.viewModel.movement.layout.worldSize,
      viewportSize: tester.getSize(find.byType(SpaceView)),
      focus: space.viewModel.position,
      zoom: space.cameraZoom,
    );
    final destination = viewport.worldToScreen(const WorldPoint(75, 650));
    await tester.tapAt(
      tester.getTopLeft(find.byType(SpaceView)) +
          Offset(destination.dx, destination.dy),
    );
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(space.viewModel.nearbyInteractionId, 'togetherRoom');
    await tester.tap(find.byKey(const Key('space_interact_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(TogetherPage), findsOneWidget);
    expect(find.text('입장하기'), findsOneWidget);

    await tester.tap(find.byKey(const Key('together_back')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SpaceView), findsOneWidget);
  });

  testWidgets('책 카드에서 다른 책을 요청하면 추천 화면이 다른 책을 보여준다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = AppServices.local();
    addTearDown(services.dispose);
    await tester.runAsync(services.catalog.list);
    await _walkToRecommendation(tester, services);
    await tester.pump(const Duration(milliseconds: 400));
    String shown() => tester
        .widget<Text>(
          find
              .descendant(
                of: find.byKey(const Key('recommendation_book_card')),
                matching: find.byType(Text),
              )
              .first,
        )
        .data!;
    final first = shown();

    await tester.tap(find.byKey(const Key('recommendation_open_card')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book_card_another')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('recommendation_book_card')), findsOneWidget);
    expect(shown(), isNot(first));
  });

  testWidgets('책 카드에서 뒤로 가면 추천받은 책이 그대로 남는다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = AppServices.local();
    addTearDown(services.dispose);
    await tester.runAsync(services.catalog.list);
    await _walkToRecommendation(tester, services);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('recommendation_book_card')), findsOneWidget);
    final before = find
        .descendant(
          of: find.byKey(const Key('recommendation_book_card')),
          matching: find.byType(Text),
        )
        .first;
    final first = tester.widget<Text>(before).data;

    await tester.tap(find.byKey(const Key('recommendation_open_card')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book_card_close')));
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(before).data, first);
  });

  testWidgets('추천받은 책을 책장에 보관하면 나만의 책장에 보인다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = AppServices.local();
    addTearDown(services.dispose);
    await tester.runAsync(services.catalog.list);
    await _walkToRecommendation(tester, services);
    await tester.pump(const Duration(milliseconds: 400));
    final title = tester
        .widget<Text>(
          find
              .descendant(
                of: find.byKey(const Key('recommendation_book_card')),
                matching: find.byType(Text),
              )
              .first,
        )
        .data!;

    await tester.tap(find.byKey(const Key('recommendation_open_card')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('book_card_save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('book_card_remove')), findsOneWidget);
    await tester.tap(find.byKey(const Key('book_card_close')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('서점으로 돌아가기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SpaceView), findsOneWidget);

    await tester.tap(find.byKey(const Key('space_menu_toggle')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('space_menu_myBookshelf')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(const Key('bookshelf_empty')), findsNothing);
    expect(find.text(title), findsOneWidget);
  });

  testWidgets('공개 도서가 없으면 합성 도서 대신 빈 상태를 안내한다', (tester) async {
    final services = _services(
      json: '{"catalogVersion":"2026.12.05-empty","books":[]}',
    );
    addTearDown(services.dispose);
    // 번들 에셋은 가짜 시계에서 끝나지 않으므로 실제 비동기로 먼저 읽어 둔다.
    await tester.runAsync(services.catalog.list);
    await _walkToRecommendation(tester, services);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('recommendation_catalog_empty')),
      findsOneWidget,
    );
    expect(find.byType(RecommendationPage), findsNothing);
    expect(find.text('합성 도서: 쉬어가는 페이지'), findsNothing);

    await tester.tap(find.byKey(const Key('recommendation_catalog_back')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SpaceView), findsOneWidget);
  });

  testWidgets(
    'recommendation hides unreviewed books and handles no candidate',
    (tester) async {
      final draft = Book.fromJson({
        ...debugCatalogBooks().first.toJson(),
        'reviewStatus': 'draft',
      });
      await tester.pumpWidget(
        MaterialApp(
          home: RecommendationPage(
            books: [draft],
            catalogVersion: debugCatalogVersion,
            theme: EmotionTheme.tiredDay,
            restGoal: RestGoal.comfort,
            onRest: () {},
            onReturnToShop: () {},
          ),
        ),
      );
      expect(find.textContaining('조건에 맞는 책이 없어요'), findsOneWidget);
      expect(find.byKey(const Key('recommendation_book_card')), findsNothing);
    },
  );

  testWidgets('stale catalog version shows recoverable error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RecommendationPage(
          books: debugCatalogBooks(),
          catalogVersion: 'stale',
          theme: EmotionTheme.tiredDay,
          restGoal: RestGoal.comfort,
          onRest: () {},
          onReturnToShop: () {},
        ),
      ),
    );
    expect(find.textContaining('카탈로그가 바뀌어'), findsOneWidget);
    expect(find.byKey(const Key('recommendation_book_card')), findsNothing);
  });
}
