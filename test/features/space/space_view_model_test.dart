import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/space_layout.dart';
import 'package:pogeunmungo/features/space/domain/space_movement.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';
import 'package:pogeunmungo/features/space/presentation/space_view_model.dart';

SpaceViewModel _viewModel({WorldPoint start = const WorldPoint(40, 60)}) {
  final movement = SpaceMovement(
    layout: SpaceLayout(
      worldSize: const Size(200, 400),
      obstacles: const [Rect.fromLTRB(60, 150, 140, 250)],
      zones: const [
        InteractionZone(
          interactionId: 'librarianCounter',
          center: WorldPoint(100, 120),
          interactionRadius: 40,
        ),
      ],
    ),
    start: start,
    radius: 10,
    speed: 100,
  );
  return SpaceViewModel(movement: movement);
}

Duration ms(int value) => Duration(milliseconds: value);

void main() {
  group('state', () {
    test('mirrors the movement at the start', () {
      final vm = _viewModel();

      expect(vm.position, const WorldPoint(40, 60));
      expect(vm.facing, Facing.down);
      expect(vm.nearbyInteractionId, isNull);
      expect(vm.joystick, Offset.zero);
      expect(vm.target, isNull);
    });
  });

  group('tick', () {
    test('the first tick only sets the time baseline', () {
      final vm = _viewModel()..setJoystick(const Offset(1, 0));

      vm.tick(ms(5000));

      expect(vm.position, const WorldPoint(40, 60));
    });

    test('moves by the time since the previous tick', () {
      final vm = _viewModel()..setJoystick(const Offset(1, 0));

      vm.tick(ms(0));
      vm.tick(ms(100));

      expect(vm.position.x, closeTo(50, 1e-9));
    });

    test('uses elapsed differences, not absolute elapsed time', () {
      final vm = _viewModel()..setJoystick(const Offset(1, 0));

      vm.tick(ms(1000));
      vm.tick(ms(1050));
      vm.tick(ms(1100));

      expect(vm.position.x, closeTo(50, 1e-9));
    });

    test('ignores a tick that does not advance time', () {
      final vm = _viewModel()..setJoystick(const Offset(1, 0));

      vm.tick(ms(100));
      vm.tick(ms(100));
      vm.tick(ms(50));

      expect(vm.position, const WorldPoint(40, 60));
    });

    test('does not move without joystick input or target', () {
      final vm = _viewModel();

      vm.tick(ms(0));
      vm.tick(ms(100));

      expect(vm.position, const WorldPoint(40, 60));
    });

    test('follows the facing of the joystick', () {
      final vm = _viewModel()..setJoystick(const Offset(-1, 0));

      vm.tick(ms(0));
      vm.tick(ms(50));

      expect(vm.facing, Facing.left);
    });
  });

  group('notifications', () {
    test('notifies when the character moves', () {
      final vm = _viewModel()..setJoystick(const Offset(1, 0));
      var count = 0;
      vm.addListener(() => count++);

      vm.tick(ms(0));
      vm.tick(ms(50));

      expect(count, 1);
    });

    test('does not notify when nothing changed', () {
      final vm = _viewModel();
      var count = 0;
      vm.addListener(() => count++);

      vm.tick(ms(0));
      vm.tick(ms(50));
      vm.tick(ms(100));

      expect(count, 0);
    });

    test('does not notify while blocked against a wall', () {
      final vm = _viewModel(start: const WorldPoint(90, 140))
        ..setJoystick(const Offset(0, 1));
      var count = 0;
      vm.addListener(() => count++);

      vm.tick(ms(0));
      vm.tick(ms(50));
      vm.tick(ms(100));

      expect(count, 0);
    });

    test('notifies when only the facing changes', () {
      // 월드 왼쪽 위 모서리: 왼쪽으로 가려 해도 위치는 그대로, 바라보는 방향만 바뀐다.
      final vm = _viewModel(start: const WorldPoint(10, 10))
        ..setJoystick(const Offset(-1, 0));
      var count = 0;
      vm.addListener(() => count++);

      vm.tick(ms(0));
      vm.tick(ms(50));

      expect(vm.position, const WorldPoint(10, 10));
      expect(vm.facing, Facing.left);
      expect(count, 1);
    });

    test('reports the interaction zone entered while walking', () {
      final vm = _viewModel(start: const WorldPoint(100, 40))
        ..setJoystick(const Offset(0, 1));

      vm.tick(ms(0));
      for (var t = 50; t <= 500; t += 50) {
        vm.tick(ms(t));
      }

      expect(vm.nearbyInteractionId, 'librarianCounter');
    });

    test('notifies when joystick or target state changes', () {
      final vm = _viewModel();
      var count = 0;
      vm.addListener(() => count++);

      vm.setJoystick(const Offset(1, 0));
      expect(count, 1);
      vm.setJoystick(const Offset(1, 0)); // 같은 값은 알리지 않는다
      expect(count, 1);
      vm.releaseJoystick();
      expect(count, 2);
      vm.releaseJoystick(); // 이미 0이면 알리지 않는다
      expect(count, 2);
      vm.walkTo(const WorldPoint(150, 80));
      expect(count, 3);
    });
  });

  group('joystick', () {
    test('ignores non-finite values', () {
      final vm = _viewModel()..setJoystick(const Offset(0.5, 0));

      vm.setJoystick(const Offset(double.nan, 0));
      vm.setJoystick(const Offset(0, double.infinity));

      expect(vm.joystick, const Offset(0.5, 0));
    });

    test('release stops the movement', () {
      final vm = _viewModel()..setJoystick(const Offset(1, 0));
      vm.tick(ms(0));
      vm.tick(ms(50));
      final stopped = vm.position;

      vm.releaseJoystick();
      vm.tick(ms(100));
      vm.tick(ms(150));

      expect(vm.position, stopped);
    });
  });

  group('tap to move', () {
    test('walks to a valid target over several ticks', () {
      final vm = _viewModel();

      expect(vm.walkTo(const WorldPoint(150, 80)), isTrue);
      vm.tick(ms(0));
      for (var t = 50; t <= 3000; t += 50) {
        vm.tick(ms(t));
      }

      expect(vm.position.x, closeTo(150, 1e-6));
      expect(vm.position.y, closeTo(80, 1e-6));
      expect(vm.target, isNull);
    });

    test('rejects an invalid target', () {
      final vm = _viewModel();

      expect(vm.walkTo(const WorldPoint(100, 200)), isFalse);
      expect(vm.target, isNull);
    });
  });

  group('app lifecycle', () {
    test('onAppInactive clears joystick and target', () {
      final vm = _viewModel()
        ..setJoystick(const Offset(1, 0))
        ..walkTo(const WorldPoint(150, 80));

      vm.onAppInactive();

      expect(vm.joystick, Offset.zero);
      expect(vm.target, isNull);
    });

    test('the first tick after inactivity does not jump', () {
      final vm = _viewModel()..setJoystick(const Offset(1, 0));
      vm.tick(ms(0));
      vm.tick(ms(100));
      final before = vm.position;

      vm.onAppInactive();
      vm.setJoystick(const Offset(1, 0)); // 복귀 후 다시 누름
      vm.tick(ms(60000)); // 오래 쉰 뒤 첫 tick은 기준 시각일 뿐
      expect(vm.position, before);

      vm.tick(ms(60100));
      expect(vm.position.x, closeTo(before.x + 10, 1e-9));
    });
  });

  group('dispose', () {
    test('is safe to call and later calls do nothing', () {
      final vm = _viewModel()..setJoystick(const Offset(1, 0));

      vm.dispose();

      expect(() => vm.tick(ms(0)), returnsNormally);
      expect(() => vm.tick(ms(100)), returnsNormally);
      expect(() => vm.setJoystick(const Offset(1, 0)), returnsNormally);
      expect(() => vm.releaseJoystick(), returnsNormally);
      expect(() => vm.onAppInactive(), returnsNormally);
      expect(vm.walkTo(const WorldPoint(150, 80)), isFalse);
    });

    test('can be disposed twice without throwing', () {
      final vm = _viewModel();

      vm.dispose();

      expect(() => vm.dispose(), returnsNormally);
    });
  });
}
