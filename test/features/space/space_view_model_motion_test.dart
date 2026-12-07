import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/heading.dart';
import 'package:pogeunmungo/features/space/domain/space_layout.dart';
import 'package:pogeunmungo/features/space/domain/space_movement.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';
import 'package:pogeunmungo/features/space/presentation/space_view_model.dart';

SpaceViewModel _vm({WorldPoint start = const WorldPoint(40, 60)}) =>
    SpaceViewModel(
      movement: SpaceMovement(
        layout: SpaceLayout(
          worldSize: const Size(200, 400),
          obstacles: const [],
          zones: const [],
        ),
        start: start,
        radius: 10,
        speed: 100,
      ),
    );

Duration ms(int value) => Duration(milliseconds: value);

void main() {
  group('heading', () {
    test('처음에는 아래(정면)를 본다', () {
      expect(_vm().heading, Heading.down);
    });

    test('조이스틱 대각선 입력은 8방향 중 대각선을 향한다', () {
      final vm = _vm()..setJoystick(const Offset(1, 1));
      vm.tick(ms(0));
      vm.tick(ms(50));
      expect(vm.heading, Heading.downRight);
      expect(vm.heading.sprite, Facing.right);
    });

    test('멈춰도 마지막 방향을 유지한다', () {
      final vm = _vm()..setJoystick(const Offset(-1, -1));
      vm.tick(ms(0));
      vm.tick(ms(50));
      vm.setJoystick(Offset.zero);
      vm.tick(ms(100));
      expect(vm.heading, Heading.upLeft);
    });

    test('바닥 터치로 걸을 때도 목표 방향을 향한다', () {
      final vm = _vm();
      vm.walkTo(const WorldPoint(100, 120)); // 오른쪽 아래
      vm.tick(ms(0));
      vm.tick(ms(50));
      expect(vm.heading, Heading.downRight);
    });
  });

  group('isMoving / walkSeconds', () {
    test('처음에는 서 있다', () {
      final vm = _vm();
      expect(vm.isMoving, isFalse);
      expect(vm.walkSeconds, 0);
    });

    test('움직이는 동안 걷기 시간이 쌓인다', () {
      final vm = _vm()..setJoystick(const Offset(1, 0));
      vm.tick(ms(0));
      vm.tick(ms(50));
      vm.tick(ms(100));
      expect(vm.isMoving, isTrue);
      expect(vm.walkSeconds, closeTo(0.1, 1e-9));
    });

    test('입력을 놓으면 서고 걷기 시간이 0으로 돌아간다', () {
      final vm = _vm()..setJoystick(const Offset(1, 0));
      vm.tick(ms(0));
      vm.tick(ms(50));
      vm.setJoystick(Offset.zero);
      vm.tick(ms(100));
      expect(vm.isMoving, isFalse);
      expect(vm.walkSeconds, 0);
    });

    test('벽에 막혀 제자리면 걷지 않는다', () {
      final vm = _vm(start: const WorldPoint(190, 60))
        ..setJoystick(const Offset(1, 0));
      vm.tick(ms(0));
      vm.tick(ms(50));
      expect(vm.isMoving, isFalse);
    });

    test('서는 순간 한 번 더 알려 대기 자세로 바꾼다', () {
      final vm = _vm()..setJoystick(const Offset(1, 0));
      vm.tick(ms(0));
      vm.tick(ms(50));
      var notified = 0;
      vm.addListener(() => notified++);
      vm.setJoystick(Offset.zero); // 1
      vm.tick(ms(100)); // 멈춤 전환: 알림
      final afterStop = notified;
      vm.tick(ms(150)); // 계속 서 있음: 알림 없음
      expect(afterStop, greaterThanOrEqualTo(2));
      expect(notified, afterStop);
    });
  });
}
