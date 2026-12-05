import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';
import 'package:pogeunmungo/features/space/domain/world_viewport.dart';

void main() {
  followCameraTests();
  group('WorldPoint and ScreenPoint', () {
    test('are value objects', () {
      expect(const WorldPoint(1, 2), const WorldPoint(1, 2));
      expect(const WorldPoint(1, 2).hashCode, const WorldPoint(1, 2).hashCode);
      expect(const WorldPoint(1, 2), isNot(const WorldPoint(2, 1)));
      expect(const ScreenPoint(3, 4), const ScreenPoint(3, 4));
      expect(const ScreenPoint(3, 4), isNot(const ScreenPoint(4, 3)));
    });

    test('report whether both coordinates are finite', () {
      expect(const WorldPoint(1, 2).isFinite, isTrue);
      expect(const WorldPoint(double.nan, 2).isFinite, isFalse);
      expect(const WorldPoint(1, double.infinity).isFinite, isFalse);
      expect(const ScreenPoint(1, 2).isFinite, isTrue);
      expect(const ScreenPoint(double.negativeInfinity, 2).isFinite, isFalse);
    });
  });

  group('WorldViewport fitting', () {
    test('uses scale 1 and no offset when sizes are equal', () {
      final v = WorldViewport(
        worldSize: const Size(100, 200),
        viewportSize: const Size(100, 200),
      );

      expect(v.scale, 1);
      expect(v.offset, Offset.zero);
      expect(v.worldRectOnScreen, const Rect.fromLTWH(0, 0, 100, 200));
    });

    test('scales a same-aspect viewport without bars', () {
      final v = WorldViewport(
        worldSize: const Size(390, 844),
        viewportSize: const Size(780, 1688),
      );

      expect(v.scale, 2);
      expect(v.offset, Offset.zero);
    });

    test('adds side bars when the viewport is wider than the world', () {
      final v = WorldViewport(
        worldSize: const Size(100, 200),
        viewportSize: const Size(400, 400),
      );

      expect(v.scale, 2);
      expect(v.offset, const Offset(100, 0));
      expect(v.worldRectOnScreen, const Rect.fromLTWH(100, 0, 200, 400));
    });

    test('adds top and bottom bars when the viewport is taller', () {
      final v = WorldViewport(
        worldSize: const Size(200, 100),
        viewportSize: const Size(400, 400),
      );

      expect(v.scale, 2);
      expect(v.offset, const Offset(0, 100));
      expect(v.worldRectOnScreen, const Rect.fromLTWH(0, 100, 400, 200));
    });

    test('maps the world corners to the corners of the fitted rect', () {
      final v = WorldViewport(
        worldSize: const Size(100, 200),
        viewportSize: const Size(400, 400),
      );

      expect(
        v.worldToScreen(const WorldPoint(0, 0)),
        const ScreenPoint(100, 0),
      );
      expect(
        v.worldToScreen(const WorldPoint(100, 200)),
        const ScreenPoint(300, 400),
      );
    });

    test('exposes the same scale for both axes (uniform scale)', () {
      final v = WorldViewport(
        worldSize: const Size(100, 200),
        viewportSize: const Size(300, 900),
      );
      const a = WorldPoint(10, 20);
      const b = WorldPoint(70, 150);
      final sa = v.worldToScreen(a);
      final sb = v.worldToScreen(b);

      final worldDistance = math.sqrt(
        math.pow(70 - 10, 2) + math.pow(150 - 20, 2),
      );
      final screenDistance = math.sqrt(
        math.pow(sb.dx - sa.dx, 2) + math.pow(sb.dy - sa.dy, 2),
      );

      expect(screenDistance, closeTo(worldDistance * v.scale, 1e-9));
      expect(sb.dx - sa.dx, closeTo(60 * v.scale, 1e-9));
      expect(sb.dy - sa.dy, closeTo(130 * v.scale, 1e-9));
    });
  });

  group('WorldViewport conversion', () {
    const viewports = [
      Size(390, 844),
      Size(430, 932),
      Size(375, 667),
      Size(820, 1180),
      Size(844, 390),
    ];
    const points = [
      WorldPoint(0, 0),
      WorldPoint(100, 200),
      WorldPoint(33.3, 150.7),
      WorldPoint(-10, 250),
    ];

    test('screenToWorld inverts worldToScreen for common device sizes', () {
      for (final size in viewports) {
        final v = WorldViewport(
          worldSize: const Size(100, 200),
          viewportSize: size,
        );
        for (final p in points) {
          final back = v.screenToWorld(v.worldToScreen(p));
          expect(back.x, closeTo(p.x, 1e-9), reason: '$size $p');
          expect(back.y, closeTo(p.y, 1e-9), reason: '$size $p');
        }
      }
    });

    test('a tap in a letterbox bar maps outside the world', () {
      final v = WorldViewport(
        worldSize: const Size(100, 200),
        viewportSize: const Size(400, 400),
      );
      final world = v.screenToWorld(const ScreenPoint(10, 200));

      expect(world.x, lessThan(0));
      expect(v.containsWorld(world), isFalse);
    });

    test('converts lengths in both directions', () {
      final v = WorldViewport(
        worldSize: const Size(100, 200),
        viewportSize: const Size(400, 400),
      );

      expect(v.worldToScreenLength(5), 10);
      expect(v.screenToWorldLength(10), 5);
    });
  });

  group('WorldViewport.containsWorld', () {
    final v = WorldViewport(
      worldSize: const Size(100, 200),
      viewportSize: const Size(100, 200),
    );

    test('accepts points inside and on the edges', () {
      expect(v.containsWorld(const WorldPoint(50, 100)), isTrue);
      expect(v.containsWorld(const WorldPoint(0, 0)), isTrue);
      expect(v.containsWorld(const WorldPoint(100, 200)), isTrue);
    });

    test('rejects points outside or not finite', () {
      expect(v.containsWorld(const WorldPoint(-0.1, 10)), isFalse);
      expect(v.containsWorld(const WorldPoint(10, 200.1)), isFalse);
      expect(v.containsWorld(const WorldPoint(double.nan, 10)), isFalse);
      expect(v.containsWorld(const WorldPoint(10, double.infinity)), isFalse);
    });
  });

  group('WorldViewport validation', () {
    test('rejects sizes that are zero, negative or not finite', () {
      const bad = [
        Size(0, 100),
        Size(100, 0),
        Size(-1, 100),
        Size(100, -1),
        Size(double.nan, 100),
        Size(100, double.infinity),
      ];
      for (final size in bad) {
        expect(
          () => WorldViewport(
            worldSize: size,
            viewportSize: const Size(100, 100),
          ),
          throwsArgumentError,
          reason: 'world $size',
        );
        expect(
          () => WorldViewport(
            worldSize: const Size(100, 100),
            viewportSize: size,
          ),
          throwsArgumentError,
          reason: 'viewport $size',
        );
      }
    });
  });
}

void followCameraTests() {
  group('following camera', () {
    const world = Size(400, 600);
    const view = Size(400, 800);

    test('zoom 1 matches the letterbox viewport', () {
      final base = WorldViewport(worldSize: world, viewportSize: view);
      final follow = WorldViewport.following(
        worldSize: world,
        viewportSize: view,
        focus: const WorldPoint(200, 300),
        zoom: 1,
      );
      expect(follow.scale, base.scale);
      expect(follow.offset, base.offset);
    });

    test('focus lands on the anchor when not clamped', () {
      final v = WorldViewport.following(
        worldSize: world,
        viewportSize: view,
        focus: const WorldPoint(200, 300),
        zoom: 2,
        anchor: const Offset(0.5, 0.6),
      );
      final p = v.worldToScreen(const WorldPoint(200, 300));
      expect(p.dx, closeTo(200, 0.001));
      expect(p.dy, closeTo(480, 0.001));
    });

    test('camera never shows outside the world', () {
      final v = WorldViewport.following(
        worldSize: world,
        viewportSize: view,
        focus: const WorldPoint(0, 0),
        zoom: 2,
      );
      final r = v.worldRectOnScreen;
      expect(r.left, lessThanOrEqualTo(0));
      expect(r.top, lessThanOrEqualTo(0));
      expect(r.right, greaterThanOrEqualTo(view.width));
      final far = WorldViewport.following(
        worldSize: world,
        viewportSize: view,
        focus: const WorldPoint(400, 600),
        zoom: 2,
      );
      expect(far.worldRectOnScreen.right, greaterThanOrEqualTo(view.width));
    });

    test('screen and world conversions stay inverse under zoom', () {
      final v = WorldViewport.following(
        worldSize: world,
        viewportSize: view,
        focus: const WorldPoint(120, 200),
        zoom: 1.7,
      );
      const point = WorldPoint(150, 250);
      final back = v.screenToWorld(v.worldToScreen(point));
      expect(back.x, closeTo(point.x, 1e-9));
      expect(back.y, closeTo(point.y, 1e-9));
    });

    test('invalid zoom is rejected', () {
      expect(
        () => WorldViewport.following(
          worldSize: world,
          viewportSize: view,
          focus: const WorldPoint(0, 0),
          zoom: 0,
        ),
        throwsArgumentError,
      );
    });
  });
}
