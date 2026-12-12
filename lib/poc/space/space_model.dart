import 'dart:math' as math;

import 'package:flutter/painting.dart';

enum Facing { up, down, left, right }

class SpaceModel {
  SpaceModel({this.position = const Offset(0.5, 0.85)});

  static const radius = 0.025;
  static const speed = 0.32;
  static const obstacles = <Rect>[
    Rect.fromLTRB(0.18, 0.28, 0.42, 0.47),
    Rect.fromLTRB(0.58, 0.28, 0.82, 0.47),
  ];
  static const interactions = <String, Offset>{
    '사서': Offset(0.5, 0.18),
    '책장': Offset(0.3, 0.38),
    '휴식': Offset(0.7, 0.38),
  };

  Offset position;
  Facing facing = Facing.up;

  bool canStandAt(Offset point) {
    if (!point.dx.isFinite ||
        !point.dy.isFinite ||
        point.dx < radius ||
        point.dx > 1 - radius ||
        point.dy < radius ||
        point.dy > 1 - radius) {
      return false;
    }
    return obstacles.every(
      (rect) =>
          point.dx + radius <= rect.left ||
          point.dx - radius >= rect.right ||
          point.dy + radius <= rect.top ||
          point.dy - radius >= rect.bottom,
    );
  }

  String? get nearbyInteraction {
    for (final entry in interactions.entries) {
      if ((position - entry.value).distance <= 0.15) {
        return entry.key;
      }
    }
    return null;
  }

  void move(Offset input, double seconds) {
    if (!seconds.isFinite ||
        seconds <= 0 ||
        !input.dx.isFinite ||
        !input.dy.isFinite ||
        input == Offset.zero) {
      return;
    }
    final magnitude = input.distance;
    final direction = input / math.max(1, magnitude);
    if (direction.dx.abs() > direction.dy.abs()) {
      facing = direction.dx > 0 ? Facing.right : Facing.left;
    } else {
      facing = direction.dy > 0 ? Facing.down : Facing.up;
    }
    final delta = direction * (speed * seconds);
    final steps = math.max(1, (delta.distance / radius).ceil());
    final step = delta / steps.toDouble();
    for (var i = 0; i < steps; i++) {
      final x = position + Offset(step.dx, 0);
      if (canStandAt(x)) position = x;
      final y = position + Offset(0, step.dy);
      if (canStandAt(y)) position = y;
    }
  }
}
