import 'dart:math' as math;
import 'dart:ui';

import 'heading.dart';
import 'space_layout.dart';
import 'world_point.dart';

/// 캐릭터가 바라보는 방향. 이동 입력의 우세한 축을 따른다.
enum Facing { up, down, left, right }

/// 한 프레임으로 인정하는 최대 시간(초). 멈췄다 돌아온 프레임이 캐릭터를 크게
/// 순간이동시키지 않게 자른다.
const maxFrameSeconds = 0.1;

/// 밀어낸 뒤 부동소수점 오차로 반경에 1e-9 이내로 못 미쳐도 접촉(허용)으로 본다.
const _contactTolerance = 1e-9;

/// 여러 가구를 번갈아 밀어내 겹침을 해소하는 최대 반복 횟수.
const _maxResolvePasses = 4;

/// 목표까지 남은 거리가 이 값 이하면 도착으로 본다(월드 단위).
const _arrivalEpsilon = 1e-6;

/// 한 프레임에 이만큼도 못 움직이면 막혔다고 본다(월드 단위).
const _progressEpsilon = 1e-9;

/// 발 기준 원형 캐릭터의 이동과 충돌.
///
/// 위치는 기준 월드의 **발 중심**이다. 월드 경계는 반경만큼 안쪽에서, 가구는
/// 사각형과의 최단 거리가 반경 이상일 때만 설 수 있다(모서리는 둥글게 취급).
/// 이동은 반경의 1/4 이하 보폭으로 나눠 처리해 빠른 이동에서도 관통하지 않고,
/// 가구와 겹치면 접촉면의 법선 방향으로 밀어내 벽과 둥근 모서리를 따라
/// 미끄러진다. 벽에 막히면 접촉 위치에 정확히 붙는다.
///
/// 반경·속도는 조작감과 디자인에 따라 정해지므로 호출 측이 넘긴다.
class SpaceMovement {
  /// [radius]·[speed]가 유한한 양수가 아니거나 [start]에 설 수 없으면
  /// [ArgumentError].
  SpaceMovement({
    required this.layout,
    required WorldPoint start,
    required this.radius,
    required this.speed,
  }) : _position = start {
    if (!radius.isFinite || radius <= 0) {
      throw ArgumentError.value(radius, 'radius', '유한한 양수여야 합니다');
    }
    if (!speed.isFinite || speed <= 0) {
      throw ArgumentError.value(speed, 'speed', '유한한 양수여야 합니다');
    }
    if (!canStandAt(start)) {
      throw ArgumentError.value(start, 'start', '설 수 없는 위치입니다');
    }
  }

  final SpaceLayout layout;

  /// 발 중심의 충돌 반경(월드 단위).
  final double radius;

  /// 최대 이동 속도(월드 단위/초).
  final double speed;

  WorldPoint _position;
  Facing _facing = Facing.down;
  Heading _heading = Heading.down;
  WorldPoint? _target;

  WorldPoint get position => _position;
  Facing get facing => _facing;

  /// 마지막으로 향한 8방향. 대각선 이동도 구분하며 멈춰도 유지된다.
  Heading get heading => _heading;

  /// 바닥 터치로 걸어가는 중인 목표. 없으면 null.
  WorldPoint? get target => _target;

  /// 가까운 접근 영역의 ID. 영역 안(경계 포함)에서 중심이 가장 가까운 영역이며,
  /// 거리가 같으면 먼저 정의된 영역이다. 없으면 null.
  String? get nearbyInteractionId {
    String? nearest;
    var nearestDistance = double.infinity;
    for (final zone in layout.zones) {
      final distance = (Offset(
        zone.center.x - _position.x,
        zone.center.y - _position.y,
      )).distance;
      if (distance <= zone.interactionRadius && distance < nearestDistance) {
        nearest = zone.interactionId;
        nearestDistance = distance;
      }
    }
    return nearest;
  }

  /// [point]에 설 수 있는지: 유한하고, 월드 경계 안쪽(반경 여유)이며, 어떤
  /// 가구와도 겹치지 않는다(접촉은 허용).
  bool canStandAt(WorldPoint point) =>
      point.isFinite && _inBounds(point) && _clearOfObstacles(point);

  /// 바닥 터치 목표 [target]으로 걷기 시작한다. 설 수 없는 곳(가구 안, 경계
  /// 밖, 비유한 좌표)이면 아무것도 바꾸지 않고 false를 돌려준다(진행 중인
  /// 목표는 유지).
  bool walkTo(WorldPoint target) {
    if (!canStandAt(target)) return false;
    _target = target;
    return true;
  }

  /// 걷던 목표를 취소해 멈춘다. 앱이 비활성화되는 등 입력이 끊길 때 쓴다.
  void releaseInput() => _target = null;

  /// 한 프레임([seconds]초)을 진행한다.
  ///
  /// - [input]이 영 벡터가 아니면 조이스틱 이동이며 걷던 목표를 취소한다. 길이가
  ///   1을 넘으면 정규화하고 1 미만이면 그만큼 느리게 움직인다.
  /// - 영 벡터이고 목표가 있으면 목표 쪽으로 걷는다. 도착하거나 막혀서 더
  ///   나아가지 못하면 목표를 취소한다.
  /// - 0 이하·비유한 시간이나 비유한 입력은 무시한다.
  void advance(Offset input, double seconds) {
    if (!seconds.isFinite || seconds <= 0) return;
    if (!input.dx.isFinite || !input.dy.isFinite) return;
    final dt = math.min(seconds, maxFrameSeconds);
    if (input != Offset.zero) {
      _target = null;
      final magnitude = input.distance;
      final direction = input / magnitude;
      _facing = _facingOf(direction);
      _heading = Heading.fromDirection(direction);
      _move(direction * (speed * math.min(1, magnitude) * dt));
    } else if (_target != null) {
      _walkTowardTarget(dt);
    }
  }

  void _walkTowardTarget(double dt) {
    final target = _target!;
    final to = Offset(target.x - _position.x, target.y - _position.y);
    final distance = to.distance;
    if (distance <= _arrivalEpsilon) {
      _target = null;
      return;
    }
    _facing = _facingOf(to / distance);
    _heading = Heading.fromDirection(to);
    final stepLength = speed * dt;
    final before = _position;
    _move(distance <= stepLength ? to : to / distance * stepLength);
    final moved = Offset(
      _position.x - before.x,
      _position.y - before.y,
    ).distance;
    final remaining = Offset(
      target.x - _position.x,
      target.y - _position.y,
    ).distance;
    if (remaining <= _arrivalEpsilon || moved <= _progressEpsilon) {
      _target = null;
    }
  }

  void _move(Offset delta) {
    final steps = math.max(1, (delta.distance / (radius / 4)).ceil());
    final step = delta / steps.toDouble();
    for (var i = 0; i < steps; i++) {
      _position = _stepOnce(_position, step);
    }
  }

  /// [from]에서 한 보폭 [step]을 대각선 그대로 움직인 뒤, 가구와 겹치면 접촉면의
  /// 법선 방향으로 밀어내 반경 거리에 붙인다. 법선 성분이 사라지고 접선 성분만
  /// 남으므로 평평한 벽은 따라 미끄러지고 둥근 모서리는 돌아간다. 월드 경계는
  /// 좌표를 잘라 같은 효과를 낸다. 여러 가구에 끼어 해소되지 않으면 이동하지
  /// 않는다.
  WorldPoint _stepOnce(WorldPoint from, Offset step) {
    var p = _clampToBounds(WorldPoint(from.x + step.dx, from.y + step.dy));
    for (var pass = 0; pass < _maxResolvePasses; pass++) {
      var pushed = false;
      for (final rect in layout.obstacles) {
        final resolved = _pushOut(p, rect);
        if (resolved != null) {
          p = _clampToBounds(resolved);
          pushed = true;
        }
      }
      if (!pushed) return p;
    }
    return _clearOfObstacles(p) ? p : from;
  }

  /// [p]가 [rect]와 겹치면 반경 거리까지 밀어낸 위치를, 아니면 null을 돌려준다.
  WorldPoint? _pushOut(WorldPoint p, Rect rect) {
    final closestX = p.x.clamp(rect.left, rect.right);
    final closestY = p.y.clamp(rect.top, rect.bottom);
    final dx = p.x - closestX;
    final dy = p.y - closestY;
    final distanceSquared = dx * dx + dy * dy;
    if (distanceSquared >= radius * radius - _contactTolerance) return null;
    if (distanceSquared > 0) {
      final distance = math.sqrt(distanceSquared);
      return WorldPoint(
        closestX + dx / distance * radius,
        closestY + dy / distance * radius,
      );
    }
    // 중심이 사각형 안(보폭이 반경보다 작아 정상 이동에서는 없는 경우)이면 가장
    // 가까운 면 밖으로 내보낸다.
    final toLeft = p.x - rect.left;
    final toRight = rect.right - p.x;
    final toTop = p.y - rect.top;
    final toBottom = rect.bottom - p.y;
    final nearest = math.min(
      math.min(toLeft, toRight),
      math.min(toTop, toBottom),
    );
    if (nearest == toLeft) return WorldPoint(rect.left - radius, p.y);
    if (nearest == toRight) return WorldPoint(rect.right + radius, p.y);
    if (nearest == toTop) return WorldPoint(p.x, rect.top - radius);
    return WorldPoint(p.x, rect.bottom + radius);
  }

  /// 발 중심이 있을 수 있는 가장 바깥 사각형: 월드 경계의 반경 여유와 걷기
  /// 영역([SpaceLayout.walkArea])의 교집합.
  Rect get _bounds {
    final size = layout.worldSize;
    final area = layout.walkArea;
    return Rect.fromLTRB(
      math.max(radius, area?.left ?? 0),
      math.max(radius, area?.top ?? 0),
      math.min(size.width - radius, area?.right ?? size.width),
      math.min(size.height - radius, area?.bottom ?? size.height),
    );
  }

  WorldPoint _clampToBounds(WorldPoint p) {
    final b = _bounds;
    return WorldPoint(p.x.clamp(b.left, b.right), p.y.clamp(b.top, b.bottom));
  }

  bool _inBounds(WorldPoint p) {
    final b = _bounds;
    return p.x >= b.left && p.x <= b.right && p.y >= b.top && p.y <= b.bottom;
  }

  bool _clearOfObstacles(WorldPoint p) {
    for (final rect in layout.obstacles) {
      final dx = p.x - p.x.clamp(rect.left, rect.right);
      final dy = p.y - p.y.clamp(rect.top, rect.bottom);
      if (dx * dx + dy * dy < radius * radius - _contactTolerance) {
        return false;
      }
    }
    return true;
  }

  static Facing _facingOf(Offset direction) {
    if (direction.dx.abs() > direction.dy.abs()) {
      return direction.dx > 0 ? Facing.right : Facing.left;
    }
    return direction.dy > 0 ? Facing.down : Facing.up;
  }
}
