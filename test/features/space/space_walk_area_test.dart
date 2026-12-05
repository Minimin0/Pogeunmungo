import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/space_layout.dart';
import 'package:pogeunmungo/features/space/domain/space_movement.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';

// 월드 200x400. 바닥은 y 150 아래, 좌우 20~180만 걸을 수 있다(그 밖은 벽·책장).
const _world = Size(200, 400);
const _floor = Rect.fromLTRB(20, 150, 180, 400);

SpaceMovement _movement({WorldPoint start = const WorldPoint(100, 300)}) =>
    SpaceMovement(
      layout: SpaceLayout(worldSize: _world, walkArea: _floor),
      start: start,
      radius: 10,
      speed: 100,
    );

void _walk(SpaceMovement m, Offset input, double seconds) {
  for (var t = 0.0; t < seconds; t += 0.05) {
    m.advance(input, 0.05);
  }
}

void main() {
  group('walk area', () {
    test('never lets the feet go above the floor line', () {
      final m = _movement();
      _walk(m, const Offset(0, -1), 5);
      expect(m.position.y, 150);
    });

    test('stops at the side limits', () {
      final m = _movement();
      _walk(m, const Offset(-1, 0), 5);
      expect(m.position.x, 20);
      _walk(m, const Offset(1, 0), 5);
      expect(m.position.x, 180);
    });

    test('slides along the edge when walking diagonally into it', () {
      final m = _movement(start: const WorldPoint(100, 155));
      _walk(m, const Offset(1, -1), 1);
      expect(m.position.y, 150);
      expect(m.position.x, greaterThan(100));
    });

    test('tapping outside the floor is rejected', () {
      final m = _movement();
      expect(m.walkTo(const WorldPoint(100, 100)), isFalse);
      expect(m.walkTo(const WorldPoint(10, 300)), isFalse);
      expect(m.walkTo(const WorldPoint(100, 200)), isTrue);
    });

    test('start outside the floor is rejected', () {
      expect(
        () => _movement(start: const WorldPoint(100, 100)),
        throwsArgumentError,
      );
    });

    test('without a walk area the whole world is walkable', () {
      final m = SpaceMovement(
        layout: SpaceLayout(worldSize: _world),
        start: const WorldPoint(100, 300),
        radius: 10,
        speed: 100,
      );
      _walk(m, const Offset(0, -1), 5);
      expect(m.position.y, 10);
    });

    test('walk area must lie inside the world', () {
      expect(
        () => SpaceLayout(
          worldSize: _world,
          walkArea: const Rect.fromLTRB(-5, 0, 100, 100),
        ),
        throwsArgumentError,
      );
      expect(
        () => SpaceLayout(worldSize: _world, walkArea: Rect.zero),
        throwsArgumentError,
      );
    });
  });
}
