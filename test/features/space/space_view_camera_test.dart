import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/space_layout.dart';
import 'package:pogeunmungo/features/space/domain/space_movement.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';
import 'package:pogeunmungo/features/space/presentation/space_view_model.dart';
import 'package:pogeunmungo/shared/audio/sfx_id.dart';
import 'package:pogeunmungo/shared/audio/sfx_scope.dart';

import '../../support/recording_sfx_player.dart';

SpaceViewModel _vm() => SpaceViewModel(
  movement: SpaceMovement(
    layout: SpaceLayout(
      worldSize: const Size(400, 800),
      obstacles: const [],
      zones: const [],
    ),
    start: const WorldPoint(200, 400),
    radius: 10,
    speed: 100,
  ),
);

Future<(SpaceViewModel, RecordingSfxPlayer)> _pump(
  WidgetTester tester, {
  double zoom = 1,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final vm = _vm();
  addTearDown(vm.dispose);
  final sfx = RecordingSfxPlayer();
  await tester.pumpWidget(
    SfxScope(
      player: sfx,
      child: MaterialApp(
        home: Scaffold(
          body: SpaceView(
            viewModel: vm,
            menuItems: const [],
            onInteract: (_) {},
            cameraZoom: zoom,
          ),
        ),
      ),
    ),
  );
  return (vm, sfx);
}

Future<void> _walk(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Offset _character(WidgetTester tester) =>
    tester.getCenter(find.byKey(const Key('space_character')));

void main() {
  testWidgets('걷는 동안 발걸음 소리를 일정 간격으로 요청한다', (tester) async {
    final (vm, sfx) = await _pump(tester);
    vm.setJoystick(const Offset(1, 0));
    await _walk(tester, 12); // 약 1.1초 걷기
    final steps = sfx.played.where((id) => id == SfxId.footstep).length;
    expect(steps, inInclusiveRange(2, 3));
  });

  testWidgets('서 있으면 발걸음 소리가 나지 않는다', (tester) async {
    final (vm, sfx) = await _pump(tester);
    await _walk(tester, 10);
    expect(sfx.played, isEmpty);
    expect(vm.isMoving, isFalse);
  });

  testWidgets('확대하면 걸어도 캐릭터가 화면의 같은 높이에 머문다', (tester) async {
    final (vm, _) = await _pump(tester, zoom: 2);
    await _walk(tester, 2);
    final before = _character(tester);
    vm.setJoystick(const Offset(0, -1)); // 위쪽으로
    await _walk(tester, 10);
    final after = _character(tester);
    expect(
      (after.dy - before.dy).abs(),
      lessThan(40),
      reason: '카메라가 따라가 화면 위치가 거의 변하지 않는다',
    );
    expect(vm.position.y, lessThan(380), reason: '월드에서는 실제로 이동했다');
  });

  testWidgets('확대 상태에서도 바닥을 눌러 걸어갈 수 있다', (tester) async {
    final (vm, _) = await _pump(tester, zoom: 2);
    await _walk(tester, 2);
    final start = vm.position;
    final c = _character(tester);
    await tester.tapAt(c + const Offset(60, 0));
    await _walk(tester, 6);
    expect(vm.position.x, greaterThan(start.x));
  });
}
