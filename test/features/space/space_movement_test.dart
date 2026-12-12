import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/space_layout.dart';
import 'package:pogeunmungo/features/space/domain/space_movement.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';

// 월드 200x400, 중앙 상단에 가구(카운터) 하나. 캐릭터 반경 10, 속도 100/s.
const _world = Size(200, 400);
const _counter = Rect.fromLTRB(60, 150, 140, 250);
const _radius = 10.0;

SpaceLayout _layout({List<Rect> obstacles = const [_counter]}) =>
    SpaceLayout(worldSize: _world, obstacles: obstacles);

SpaceMovement _movement({
  WorldPoint start = const WorldPoint(100, 60),
  double speed = 100,
  List<Rect> obstacles = const [_counter],
}) => SpaceMovement(
  layout: _layout(obstacles: obstacles),
  start: start,
  radius: _radius,
  speed: speed,
);

/// 원 중심에서 사각형까지의 최단 거리.
double _distanceToRect(WorldPoint p, Rect rect) {
  final dx = p.x - p.x.clamp(rect.left, rect.right);
  final dy = p.y - p.y.clamp(rect.top, rect.bottom);
  return math.sqrt(dx * dx + dy * dy);
}

double _distance(WorldPoint a, WorldPoint b) =>
    math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));

void main() {
  group('construction', () {
    test('starts at the given walkable position facing down', () {
      final m = _movement(start: const WorldPoint(30, 40));

      expect(m.position, const WorldPoint(30, 40));
      expect(m.facing, Facing.down);
    });

    test(
      'rejects a start inside an obstacle, outside bounds or not finite',
      () {
        for (final start in const [
          WorldPoint(100, 200),
          WorldPoint(5, 100),
          WorldPoint(100, 395),
          WorldPoint(double.nan, 100),
          WorldPoint(100, double.infinity),
        ]) {
          expect(
            () => _movement(start: start),
            throwsArgumentError,
            reason: '$start',
          );
        }
      },
    );

    test('rejects a radius or speed that is not a finite positive number', () {
      for (final bad in [0.0, -1.0, double.nan, double.infinity]) {
        expect(
          () => SpaceMovement(
            layout: _layout(),
            start: const WorldPoint(100, 60),
            radius: bad,
            speed: 100,
          ),
          throwsArgumentError,
          reason: 'radius $bad',
        );
        expect(
          () => SpaceMovement(
            layout: _layout(),
            start: const WorldPoint(100, 60),
            radius: _radius,
            speed: bad,
          ),
          throwsArgumentError,
          reason: 'speed $bad',
        );
      }
    });
  });

  group('canStandAt', () {
    final m = _movement();

    test('allows free floor and touching an obstacle or wall', () {
      expect(m.canStandAt(const WorldPoint(100, 60)), isTrue);
      expect(m.canStandAt(const WorldPoint(100, 140)), isTrue); // 카운터 위에 접함
      expect(m.canStandAt(const WorldPoint(10, 10)), isTrue); // 모서리 벽에 접함
    });

    test('rejects overlap with an obstacle', () {
      expect(m.canStandAt(const WorldPoint(100, 141)), isFalse);
      expect(m.canStandAt(const WorldPoint(100, 200)), isFalse);
      expect(m.canStandAt(const WorldPoint(52, 160)), isFalse);
    });

    test('treats the obstacle corner as round, not square', () {
      // 왼쪽 위 모서리(60,150)에서 대각선으로 7px씩: 거리 약 9.9 < 반경 10
      expect(m.canStandAt(const WorldPoint(53, 143)), isFalse);
      // 7.2px씩: 거리 약 10.2 > 반경 10. 사각 근사라면 막히는 자리
      expect(m.canStandAt(const WorldPoint(52.8, 142.8)), isTrue);
    });

    test('rejects positions outside the world or not finite', () {
      expect(m.canStandAt(const WorldPoint(9.9, 100)), isFalse);
      expect(m.canStandAt(const WorldPoint(190.1, 100)), isFalse);
      expect(m.canStandAt(const WorldPoint(100, 9.9)), isFalse);
      expect(m.canStandAt(const WorldPoint(100, 390.1)), isFalse);
      expect(m.canStandAt(const WorldPoint(double.nan, 100)), isFalse);
    });
  });

  group('joystick movement', () {
    test('moves at speed times seconds in the input direction', () {
      final m = _movement(start: const WorldPoint(40, 60));

      m.advance(const Offset(1, 0), 0.1);

      expect(m.position.x, closeTo(50, 1e-9));
      expect(m.position.y, closeTo(60, 1e-9));
    });

    test('does not move faster diagonally', () {
      final m = _movement(start: const WorldPoint(40, 60));

      m.advance(const Offset(1, 1), 0.1);

      expect(
        _distance(m.position, const WorldPoint(40, 60)),
        closeTo(10, 1e-9),
      );
    });

    test('normalizes inputs larger than one', () {
      final m = _movement(start: const WorldPoint(40, 60));

      m.advance(const Offset(5, 0), 0.1);

      expect(m.position.x, closeTo(50, 1e-9));
    });

    test('scales speed with partial joystick deflection', () {
      final m = _movement(start: const WorldPoint(40, 60));

      m.advance(const Offset(0.5, 0), 0.1);

      expect(m.position.x, closeTo(45, 1e-9));
    });

    test('faces the dominant axis and prefers vertical on a tie', () {
      final cases = {
        const Offset(1, 0): Facing.right,
        const Offset(-1, 0): Facing.left,
        const Offset(0, 1): Facing.down,
        const Offset(0, -1): Facing.up,
        const Offset(1, 0.4): Facing.right,
        const Offset(-0.4, -1): Facing.up,
        const Offset(1, 1): Facing.down,
        const Offset(1, -1): Facing.up,
      };
      for (final entry in cases.entries) {
        final m = _movement(start: const WorldPoint(40, 60));
        m.advance(entry.key, 0.05);
        expect(m.facing, entry.value, reason: '${entry.key}');
      }
    });

    test('covers the same distance for one long and many short frames', () {
      final once = _movement(start: const WorldPoint(40, 60));
      final many = _movement(start: const WorldPoint(40, 60));

      once.advance(const Offset(1, 0.3), 0.1);
      for (var i = 0; i < 10; i++) {
        many.advance(const Offset(1, 0.3), 0.01);
      }

      expect(many.position.x, closeTo(once.position.x, 1e-9));
      expect(many.position.y, closeTo(once.position.y, 1e-9));
    });

    test('ignores zero, negative, non-finite time and input', () {
      final m = _movement(start: const WorldPoint(40, 60));

      m.advance(const Offset(1, 0), 0);
      m.advance(const Offset(1, 0), -0.1);
      m.advance(const Offset(1, 0), double.nan);
      m.advance(const Offset(1, 0), double.infinity);
      m.advance(const Offset(double.nan, 0), 0.1);
      m.advance(const Offset(0, double.infinity), 0.1);
      m.advance(Offset.zero, 0.1);

      expect(m.position, const WorldPoint(40, 60));
    });

    test('caps one frame so a stalled frame cannot teleport the character', () {
      final m = _movement(start: const WorldPoint(20, 60));

      m.advance(const Offset(1, 0), 5);

      expect(m.position.x, closeTo(20 + 100 * maxFrameSeconds, 1e-9));
    });
  });

  group('world bounds', () {
    test('stops one radius away from the walls', () {
      final m = _movement(start: const WorldPoint(20, 60));

      for (var i = 0; i < 40; i++) {
        m.advance(const Offset(-1, -1), 0.05);
      }

      expect(m.position.x, closeTo(_radius, 1e-9));
      expect(m.position.y, closeTo(_radius, 1e-9));
    });
  });

  group('obstacle collision', () {
    test('stops at the obstacle edge instead of entering it', () {
      final m = _movement(start: const WorldPoint(100, 100));

      for (var i = 0; i < 100; i++) {
        m.advance(const Offset(0, 1), 0.05);
      }

      expect(m.position.y, lessThanOrEqualTo(150 - _radius));
      expect(m.position.y, greaterThan(150 - _radius - _radius / 4 - 1e-9));
      expect(m.position.x, 100);
    });

    test('does not tunnel through an obstacle at high speed', () {
      final m = _movement(start: const WorldPoint(100, 60), speed: 3000);

      for (var i = 0; i < 20; i++) {
        m.advance(const Offset(0, 1), 0.1);
      }

      expect(m.position.y, lessThanOrEqualTo(150 - _radius));
    });

    test('never overlaps an obstacle along a diagonal run into a corner', () {
      final m = _movement(start: const WorldPoint(30, 100));

      for (var i = 0; i < 200; i++) {
        m.advance(const Offset(1, 1), 0.02);
        expect(
          _distanceToRect(m.position, _counter),
          greaterThanOrEqualTo(_radius - 1e-9),
          reason: 'step $i at ${m.position}',
        );
      }
    });

    test('keeps moving around a rounded corner with diagonal input', () {
      // 대각선 입력이 가구 모서리에 닿아도 X·Y가 모두 막혀 멈추면 안 된다.
      // (40,125)에서 (1,1)로 가면 왼쪽 위 모서리(60,150)의 둥근 부분에 정면으로 닿는다.
      final m = _movement(start: const WorldPoint(40, 125));

      for (var i = 0; i < 200; i++) {
        m.advance(const Offset(1, 1), 0.02);
      }

      expect(m.position.y, greaterThan(300));
    });

    test('slides along a wall when moving diagonally into it', () {
      final m = _movement(start: const WorldPoint(90, 139));

      for (var i = 0; i < 10; i++) {
        m.advance(const Offset(1, 1), 0.05);
      }

      expect(m.position.y, lessThanOrEqualTo(150 - _radius + 1e-9));
      expect(m.position.x, greaterThan(110));
    });

    test('blocks completely when moving straight into a wall', () {
      final m = _movement(start: const WorldPoint(90, 140));

      for (var i = 0; i < 10; i++) {
        m.advance(const Offset(0, 1), 0.05);
      }

      expect(m.position, const WorldPoint(90, 140));
    });
  });
}
