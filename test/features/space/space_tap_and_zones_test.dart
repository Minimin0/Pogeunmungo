import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/space_layout.dart';
import 'package:pogeunmungo/features/space/domain/space_movement.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';

const _world = Size(200, 400);
const _counter = Rect.fromLTRB(60, 150, 140, 250);

const _zones = [
  InteractionZone(
    interactionId: 'librarianCounter',
    center: WorldPoint(100, 120),
    interactionRadius: 40,
  ),
  InteractionZone(
    interactionId: 'myBookshelf',
    center: WorldPoint(30, 300),
    interactionRadius: 30,
  ),
];

SpaceMovement _movement({
  WorldPoint start = const WorldPoint(40, 60),
  List<InteractionZone> zones = const [],
}) => SpaceMovement(
  layout: SpaceLayout(
    worldSize: _world,
    obstacles: const [_counter],
    zones: zones,
  ),
  start: start,
  radius: 10,
  speed: 100,
);

/// [ticks]번, 한 번에 [dt]초씩 입력 없이 진행한다.
void _walk(SpaceMovement m, {int ticks = 400, double dt = 0.05}) {
  for (var i = 0; i < ticks; i++) {
    m.advance(Offset.zero, dt);
  }
}

void main() {
  group('tap to move', () {
    test('has no target at first', () {
      expect(_movement().target, isNull);
    });

    test('accepts a walkable target and arrives exactly', () {
      final m = _movement();

      expect(m.walkTo(const WorldPoint(150, 80)), isTrue);
      expect(m.target, const WorldPoint(150, 80));
      _walk(m);

      expect(m.position.x, closeTo(150, 1e-6));
      expect(m.position.y, closeTo(80, 1e-6));
      expect(m.target, isNull);
    });

    test('moves at the configured speed toward the target', () {
      final m = _movement();
      m.walkTo(const WorldPoint(140, 60));

      m.advance(Offset.zero, 0.1);

      expect(m.position.x, closeTo(50, 1e-9));
      expect(m.position.y, closeTo(60, 1e-9));
    });

    test('faces the target direction while walking', () {
      final right = _movement()..walkTo(const WorldPoint(150, 62));
      right.advance(Offset.zero, 0.05);
      expect(right.facing, Facing.right);

      final up = _movement(start: const WorldPoint(100, 100))
        ..walkTo(const WorldPoint(100, 30));
      up.advance(Offset.zero, 0.05);
      expect(up.facing, Facing.up);
    });

    test('does not overshoot a close target', () {
      final m = _movement();
      m.walkTo(const WorldPoint(43, 60));

      m.advance(Offset.zero, 0.1);

      expect(m.position.x, closeTo(43, 1e-9));
      expect(m.target, isNull);
    });

    test(
      'rejects targets inside an obstacle, outside bounds or not finite',
      () {
        for (final target in const [
          WorldPoint(100, 200),
          WorldPoint(5, 100),
          WorldPoint(100, 395),
          WorldPoint(double.nan, 100),
          WorldPoint(100, double.infinity),
        ]) {
          final m = _movement();
          expect(m.walkTo(target), isFalse, reason: '$target');
          expect(m.target, isNull, reason: '$target');
        }
      },
    );

    test('keeps the current target when a new tap is rejected', () {
      final m = _movement()..walkTo(const WorldPoint(150, 80));

      expect(m.walkTo(const WorldPoint(100, 200)), isFalse);

      expect(m.target, const WorldPoint(150, 80));
    });

    test('a new valid tap replaces the target', () {
      final m = _movement()..walkTo(const WorldPoint(150, 80));

      expect(m.walkTo(const WorldPoint(20, 120)), isTrue);

      expect(m.target, const WorldPoint(20, 120));
    });

    test('cancels the target when a wall blocks every move', () {
      final m = _movement(start: const WorldPoint(100, 100));
      m.walkTo(const WorldPoint(100, 300)); // 카운터 바로 뒤

      _walk(m, ticks: 60);

      expect(m.target, isNull);
      expect(m.position.x, 100);
      expect(m.position.y, lessThanOrEqualTo(140));
      expect(m.position.y, greaterThan(137));
    });

    test('slides around an obstacle corner and still arrives', () {
      final m = _movement(start: const WorldPoint(45, 100));
      m.walkTo(const WorldPoint(100, 300));

      _walk(m, ticks: 600);

      expect(m.position.x, closeTo(100, 1e-6));
      expect(m.position.y, closeTo(300, 1e-6));
      expect(m.target, isNull);
    });

    test('joystick input cancels the target and takes over', () {
      final m = _movement()..walkTo(const WorldPoint(150, 80));

      m.advance(const Offset(0, 1), 0.1);

      expect(m.target, isNull);
      expect(m.position.x, 40);
      expect(m.position.y, closeTo(70, 1e-9));
    });

    test('releaseInput clears the target so the character stops', () {
      final m = _movement()..walkTo(const WorldPoint(150, 80));
      m.advance(Offset.zero, 0.05);
      final stopped = m.position;

      m.releaseInput();
      _walk(m, ticks: 10);

      expect(m.target, isNull);
      expect(m.position, stopped);
    });

    test('zero input without a target does nothing', () {
      final m = _movement();

      _walk(m, ticks: 10);

      expect(m.position, const WorldPoint(40, 60));
    });

    test('ignores invalid time or input while walking to a target', () {
      final m = _movement()..walkTo(const WorldPoint(150, 80));

      m.advance(Offset.zero, 0);
      m.advance(Offset.zero, -1);
      m.advance(Offset.zero, double.nan);
      m.advance(const Offset(double.nan, 0), 0.1);

      expect(m.position, const WorldPoint(40, 60));
      expect(m.target, const WorldPoint(150, 80));
    });
  });

  group('interaction zones', () {
    test('has no nearby interaction without zones', () {
      expect(_movement().nearbyInteractionId, isNull);
    });

    test('reports the zone the character stands in', () {
      final m = _movement(start: const WorldPoint(100, 100), zones: _zones);

      expect(m.nearbyInteractionId, 'librarianCounter');
    });

    test('reports nothing outside every zone', () {
      final m = _movement(start: const WorldPoint(40, 60), zones: _zones);

      expect(m.nearbyInteractionId, isNull);
    });

    test('includes the boundary of the zone radius', () {
      final onEdge = _movement(start: const WorldPoint(100, 80), zones: _zones);
      final outside = _movement(
        start: const WorldPoint(100, 79),
        zones: _zones,
      );

      expect(onEdge.nearbyInteractionId, 'librarianCounter');
      expect(outside.nearbyInteractionId, isNull);
    });

    test('picks the nearest zone when zones overlap', () {
      const overlapping = [
        InteractionZone(
          interactionId: 'far',
          center: WorldPoint(100, 330),
          interactionRadius: 60,
        ),
        InteractionZone(
          interactionId: 'near',
          center: WorldPoint(130, 330),
          interactionRadius: 60,
        ),
      ];
      final m = _movement(
        start: const WorldPoint(120, 330),
        zones: overlapping,
      );

      expect(m.nearbyInteractionId, 'near');
    });

    test('prefers the earlier zone on an exact tie', () {
      const tied = [
        InteractionZone(
          interactionId: 'first',
          center: WorldPoint(90, 330),
          interactionRadius: 60,
        ),
        InteractionZone(
          interactionId: 'second',
          center: WorldPoint(110, 330),
          interactionRadius: 60,
        ),
      ];
      final m = _movement(start: const WorldPoint(100, 330), zones: tied);

      expect(m.nearbyInteractionId, 'first');
    });

    test('changes as the character walks into a zone', () {
      final m = _movement(start: const WorldPoint(100, 40), zones: _zones);
      expect(m.nearbyInteractionId, isNull);

      for (var i = 0; i < 10; i++) {
        m.advance(const Offset(0, 1), 0.05);
      }

      expect(m.nearbyInteractionId, 'librarianCounter');
    });
  });
}
