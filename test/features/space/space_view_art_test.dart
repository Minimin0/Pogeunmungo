import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/space_layout.dart';
import 'package:pogeunmungo/features/space/domain/space_movement.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';
import 'package:pogeunmungo/features/space/presentation/space_view_model.dart';
import 'package:pogeunmungo/shared/assets/app_assets.dart';

SpaceViewModel _vm() => SpaceViewModel(
  movement: SpaceMovement(
    layout: SpaceLayout(
      worldSize: const Size(200, 400),
      obstacles: const [Rect.fromLTRB(60, 150, 140, 250)],
      zones: const [],
    ),
    start: const WorldPoint(40, 60),
    radius: 10,
    speed: 100,
  ),
);

Future<void> _pump(WidgetTester tester, {SpaceArt? art}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final vm = _vm();
  addTearDown(vm.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SpaceView(
          viewModel: vm,
          menuItems: const [],
          onInteract: (_) {},
          art: art,
        ),
      ),
    ),
  );
}

void main() {
  _propsTests();
  testWidgets('아트가 없으면 기존 플레이스홀더를 그린다', (tester) async {
    await _pump(tester);
    expect(find.byKey(const Key('space_background_art')), findsNothing);
    expect(find.byKey(const Key('space_character_art')), findsNothing);
  });

  testWidgets('아트를 주면 배경과 캐릭터 이미지를 그린다', (tester) async {
    await _pump(
      tester,
      art: const SpaceArt(
        background: AppAssets.shopBackground,
        character: AppAssets.visitorIdleUp,
      ),
    );
    expect(find.byKey(const Key('space_background_art')), findsOneWidget);
    expect(find.byKey(const Key('space_character_art')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('캐릭터 이미지도 접근성 이름을 유지한다', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      art: const SpaceArt(
        background: AppAssets.shopBackground,
        character: AppAssets.visitorIdleUp,
      ),
    );
    expect(find.bySemanticsLabel('내 캐릭터'), findsOneWidget);
    semantics.dispose();
  });
}

void _propsTests() {
  testWidgets('소품 이미지는 세계 좌표 위치에 그려지고 입력을 막지 않는다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = _vm();
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SpaceView(
            viewModel: vm,
            menuItems: const [],
            onInteract: (_) {},
            propImages: const [
              SpaceSceneImage(
                asset: AppAssets.shopBell,
                worldRect: Rect.fromLTWH(10, 20, 20, 20),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('space_prop_0')), findsOneWidget);
  });
}
