import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/space_layout.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';

const _world = Size(200, 400);

InteractionZone zone(
  String id, {
  WorldPoint center = const WorldPoint(100, 100),
  double radius = 30,
}) => InteractionZone(
  interactionId: id,
  center: center,
  interactionRadius: radius,
);

void main() {
  group('SpaceLayout', () {
    test('keeps a valid world, obstacles and zones', () {
      final layout = SpaceLayout(
        worldSize: _world,
        obstacles: const [Rect.fromLTRB(60, 150, 140, 250)],
        zones: [zone('librarianCounter'), zone('myRoom')],
      );

      expect(layout.worldSize, _world);
      expect(layout.obstacles, hasLength(1));
      expect(layout.zones.map((z) => z.interactionId), [
        'librarianCounter',
        'myRoom',
      ]);
    });

    test('works without obstacles or zones', () {
      final layout = SpaceLayout(worldSize: _world);

      expect(layout.obstacles, isEmpty);
      expect(layout.zones, isEmpty);
    });

    test('exposes unmodifiable obstacle and zone lists', () {
      final layout = SpaceLayout(
        worldSize: _world,
        obstacles: const [Rect.fromLTRB(0, 0, 10, 10)],
        zones: [zone('a')],
      );

      expect(() => layout.obstacles.clear(), throwsUnsupportedError);
      expect(() => layout.zones.clear(), throwsUnsupportedError);
    });

    test('rejects an invalid world size', () {
      for (final size in [
        const Size(0, 100),
        const Size(100, -1),
        const Size(double.nan, 100),
      ]) {
        expect(() => SpaceLayout(worldSize: size), throwsArgumentError);
      }
    });

    test('rejects empty, non-finite or out-of-world obstacles', () {
      for (final rect in [
        const Rect.fromLTRB(10, 10, 10, 50),
        const Rect.fromLTRB(10, 10, 50, 10),
        const Rect.fromLTRB(double.nan, 0, 10, 10),
        const Rect.fromLTRB(-1, 0, 10, 10),
        const Rect.fromLTRB(0, 0, 201, 10),
        const Rect.fromLTRB(0, 0, 10, 401),
      ]) {
        expect(
          () => SpaceLayout(worldSize: _world, obstacles: [rect]),
          throwsArgumentError,
          reason: '$rect',
        );
      }
    });

    test('rejects zones with a blank or duplicate id', () {
      expect(
        () => SpaceLayout(worldSize: _world, zones: [zone(' ')]),
        throwsArgumentError,
      );
      expect(
        () => SpaceLayout(worldSize: _world, zones: [zone('a'), zone('a')]),
        throwsArgumentError,
      );
    });

    test('rejects zones with a bad center or radius', () {
      for (final bad in [
        zone('a', radius: 0),
        zone('a', radius: -5),
        zone('a', radius: double.nan),
        zone('a', center: const WorldPoint(double.nan, 10)),
        zone('a', center: const WorldPoint(-1, 10)),
        zone('a', center: const WorldPoint(10, 401)),
      ]) {
        expect(
          () => SpaceLayout(worldSize: _world, zones: [bad]),
          throwsArgumentError,
        );
      }
    });
  });
}
