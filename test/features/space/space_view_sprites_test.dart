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
      obstacles: const [],
      zones: const [],
    ),
    start: const WorldPoint(100, 200),
    radius: 10,
    speed: 100,
  ),
);

String _shown(WidgetTester tester) {
  final image = tester.widget<Image>(
    find.byKey(const Key('space_character_art')),
  );
  return (image.image as AssetImage).assetName;
}

Future<SpaceViewModel> _pump(WidgetTester tester) async {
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
          characterSprites: AppAssets.visitorSprites,
        ),
      ),
    ),
  );
  return vm;
}

void main() {
  testWidgets('처음에는 정면 대기 프레임을 그린다', (tester) async {
    await _pump(tester);
    expect(_shown(tester), endsWith('idle_down/00.png'));
  });

  testWidgets('오른쪽으로 걸으면 오른쪽 걷기 프레임을 그린다', (tester) async {
    final vm = await _pump(tester);
    vm.setJoystick(const Offset(1, 0));
    vm.tick(const Duration(seconds: 100));
    vm.tick(const Duration(seconds: 100, milliseconds: 50));
    await tester.pump();
    expect(_shown(tester), contains('walk_right/'));
  });

  testWidgets('위로 걸으면 뒷모습 걷기 프레임을 그린다', (tester) async {
    final vm = await _pump(tester);
    vm.setJoystick(const Offset(0, -1));
    vm.tick(const Duration(seconds: 100));
    vm.tick(const Duration(seconds: 100, milliseconds: 50));
    await tester.pump();
    expect(_shown(tester), contains('walk_up/'));
  });

  testWidgets('왼쪽 위 대각선은 왼쪽 걷기 프레임을 그린다', (tester) async {
    final vm = await _pump(tester);
    vm.setJoystick(const Offset(-1, -1));
    vm.tick(const Duration(seconds: 100));
    vm.tick(const Duration(seconds: 100, milliseconds: 50));
    await tester.pump();
    expect(_shown(tester), contains('walk_left/'));
  });

  testWidgets('멈추면 마지막 방향의 대기 프레임으로 돌아간다', (tester) async {
    final vm = await _pump(tester);
    vm.setJoystick(const Offset(1, 0));
    vm.tick(const Duration(seconds: 100));
    vm.tick(const Duration(seconds: 100, milliseconds: 50));
    vm.setJoystick(Offset.zero);
    vm.tick(const Duration(seconds: 100, milliseconds: 100));
    await tester.pump();
    expect(_shown(tester), endsWith('idle_right/00.png'));
  });

  testWidgets('접근성 이름을 유지한다', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);
    expect(find.bySemanticsLabel('내 캐릭터'), findsOneWidget);
    semantics.dispose();
  });
}
