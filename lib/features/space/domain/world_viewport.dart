import 'dart:math' as math;
import 'dart:ui';

import 'world_point.dart';

/// 고정 기준 월드를 viewport에 맞추는 변환.
///
/// 가로·세로에 **같은 배율**을 적용하고(균일 스케일) 남는 쪽은 가운데 정렬한
/// letterbox로 둔다. 그래서 충돌 반경과 이동 속도가 화면 비율과 무관하게 같은
/// 모양과 같은 월드 거리를 유지한다.
///
/// 기준 월드 크기는 디자인 원본을 확인한 뒤 확정하므로 이 클래스는 크기를
/// 상수로 갖지 않고 인자로만 받는다.
class WorldViewport {
  /// [worldSize] 또는 [viewportSize]가 0 이하이거나 유한하지 않으면
  /// [ArgumentError]. 레이아웃 첫 프레임의 0×0 크기는 호출 측에서 걸러야 한다.
  factory WorldViewport({required Size worldSize, required Size viewportSize}) {
    _checkSize(worldSize, 'worldSize');
    _checkSize(viewportSize, 'viewportSize');
    final scale = math.min(
      viewportSize.width / worldSize.width,
      viewportSize.height / worldSize.height,
    );
    final offset = Offset(
      (viewportSize.width - worldSize.width * scale) / 2,
      (viewportSize.height - worldSize.height * scale) / 2,
    );
    return WorldViewport._(worldSize, viewportSize, scale, offset);
  }

  /// 캐릭터를 따라가는 카메라. 기본 맞춤 배율에 [zoom]을 곱하고, [focus]가
  /// 화면의 [anchor] 비율 위치(0~1)에 오도록 옮긴다. 월드 밖이 보이지 않게
  /// 옮김을 자르며, 확대한 월드가 화면보다 작은 축은 가운데에 둔다.
  /// [zoom]이 1이면 letterbox 기본 변환과 같다.
  factory WorldViewport.following({
    required Size worldSize,
    required Size viewportSize,
    required WorldPoint focus,
    required double zoom,
    Offset anchor = const Offset(0.5, 0.6),
  }) {
    _checkSize(worldSize, 'worldSize');
    _checkSize(viewportSize, 'viewportSize');
    if (!zoom.isFinite || zoom <= 0) {
      throw ArgumentError.value(zoom, 'zoom', '유한한 양수여야 합니다');
    }
    if (!focus.isFinite) {
      throw ArgumentError.value(focus, 'focus', '유한한 값이어야 합니다');
    }
    final scale =
        math.min(
          viewportSize.width / worldSize.width,
          viewportSize.height / worldSize.height,
        ) *
        zoom;
    double axis(double world, double view, double focus, double anchor) {
      final scaled = world * scale;
      if (scaled <= view) return (view - scaled) / 2;
      return (view * anchor - focus * scale).clamp(view - scaled, 0.0);
    }

    final offset = Offset(
      axis(worldSize.width, viewportSize.width, focus.x, anchor.dx),
      axis(worldSize.height, viewportSize.height, focus.y, anchor.dy),
    );
    return WorldViewport._(worldSize, viewportSize, scale, offset);
  }

  const WorldViewport._(
    this.worldSize,
    this.viewportSize,
    this.scale,
    this.offset,
  );

  final Size worldSize;
  final Size viewportSize;

  /// 월드 1단위가 차지하는 화면 픽셀 수.
  final double scale;

  /// 월드 원점이 놓이는 화면 위치(letterbox 여백).
  final Offset offset;

  /// 월드가 화면에서 차지하는 영역.
  Rect get worldRectOnScreen => Rect.fromLTWH(
    offset.dx,
    offset.dy,
    worldSize.width * scale,
    worldSize.height * scale,
  );

  ScreenPoint worldToScreen(WorldPoint point) =>
      ScreenPoint(point.x * scale + offset.dx, point.y * scale + offset.dy);

  /// letterbox 여백에서 온 화면 좌표는 월드 밖(예: 음수) 좌표가 되며 값을
  /// 자르지 않는다. 터치 입력은 [containsWorld]로 걸러 사용한다.
  WorldPoint screenToWorld(ScreenPoint point) => WorldPoint(
    (point.dx - offset.dx) / scale,
    (point.dy - offset.dy) / scale,
  );

  double worldToScreenLength(double length) => length * scale;

  double screenToWorldLength(double length) => length / scale;

  /// [point]가 유한하고 월드 영역(경계 포함) 안에 있는지.
  bool containsWorld(WorldPoint point) =>
      point.isFinite &&
      point.x >= 0 &&
      point.x <= worldSize.width &&
      point.y >= 0 &&
      point.y <= worldSize.height;

  static void _checkSize(Size size, String name) {
    final valid =
        size.width.isFinite &&
        size.height.isFinite &&
        size.width > 0 &&
        size.height > 0;
    if (!valid) {
      throw ArgumentError.value(size, name, '유한한 양수 크기여야 합니다');
    }
  }
}
