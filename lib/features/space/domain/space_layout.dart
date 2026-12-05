import 'dart:ui';

import 'world_point.dart';

/// 상호작용이 가능한 접근 영역. 캐릭터의 발이 [interactionRadius] 안에 들어오면
/// 해당 상호작용 버튼이 활성화된다.
///
/// [interactionId]는 언어에 의존하지 않는 안정 ID 문자열이다(도메인 계약).
/// 라우트와의 연결은 `InteractionId`가 들어오는 공유 계약 PR 병합 후 한다.
class InteractionZone {
  const InteractionZone({
    required this.interactionId,
    required this.center,
    required this.interactionRadius,
  });

  final String interactionId;

  /// 월드 좌표의 중심.
  final WorldPoint center;

  /// 월드 거리 단위의 반경.
  final double interactionRadius;
}

/// 한 공간의 월드 크기, 충돌 영역(가구의 바닥 점유 영역), 접근 영역.
///
/// 모든 값은 기준 월드 좌표이며 월드 크기·배치 값은 디자인 원본 확인 후
/// 확정되므로 호출 측이 넘긴다.
class SpaceLayout {
  /// 잘못된 월드 크기, 비었거나 월드 밖인 장애물, 중복·빈 ID 또는 잘못된
  /// 중심·반경의 접근 영역이면 [ArgumentError].
  factory SpaceLayout({
    required Size worldSize,
    List<Rect> obstacles = const [],
    List<InteractionZone> zones = const [],
    Rect? walkArea,
  }) {
    if (!_validSize(worldSize)) {
      throw ArgumentError.value(worldSize, 'worldSize', '유한한 양수 크기여야 합니다');
    }
    final world = Offset.zero & worldSize;
    for (final rect in obstacles) {
      final finite =
          rect.left.isFinite &&
          rect.top.isFinite &&
          rect.right.isFinite &&
          rect.bottom.isFinite;
      if (!finite || rect.isEmpty) {
        throw ArgumentError.value(rect, 'obstacles', '비어 있지 않은 유한한 사각형이어야 합니다');
      }
      if (rect.left < 0 ||
          rect.top < 0 ||
          rect.right > world.right ||
          rect.bottom > world.bottom) {
        throw ArgumentError.value(rect, 'obstacles', '월드 안에 있어야 합니다');
      }
    }
    if (walkArea != null) {
      final finite =
          walkArea.left.isFinite &&
          walkArea.top.isFinite &&
          walkArea.right.isFinite &&
          walkArea.bottom.isFinite;
      if (!finite ||
          walkArea.isEmpty ||
          walkArea.left < 0 ||
          walkArea.top < 0 ||
          walkArea.right > world.right ||
          walkArea.bottom > world.bottom) {
        throw ArgumentError.value(
          walkArea,
          'walkArea',
          '월드 안의 비어 있지 않은 사각형이어야 합니다',
        );
      }
    }
    final ids = <String>{};
    for (final zone in zones) {
      if (zone.interactionId.trim().isEmpty) {
        throw ArgumentError.value(zone.interactionId, 'zones', 'ID가 비어 있습니다');
      }
      if (!ids.add(zone.interactionId)) {
        throw ArgumentError.value(zone.interactionId, 'zones', 'ID가 중복됩니다');
      }
      final center = zone.center;
      final radius = zone.interactionRadius;
      if (!center.isFinite ||
          center.x < 0 ||
          center.y < 0 ||
          center.x > worldSize.width ||
          center.y > worldSize.height) {
        throw ArgumentError.value(center, 'zones', '중심이 월드 안의 유한한 좌표여야 합니다');
      }
      if (!radius.isFinite || radius <= 0) {
        throw ArgumentError.value(radius, 'zones', '반경은 유한한 양수여야 합니다');
      }
    }
    return SpaceLayout._(
      worldSize,
      List.unmodifiable(obstacles),
      List.unmodifiable(zones),
      walkArea,
    );
  }

  const SpaceLayout._(
    this.worldSize,
    this.obstacles,
    this.zones,
    this.walkArea,
  );

  final Size worldSize;

  /// 가구가 바닥에서 차지하는 영역. 캐릭터가 들어갈 수 없다.
  final List<Rect> obstacles;

  final List<InteractionZone> zones;

  /// 발 중심이 있을 수 있는 영역(벽·책장·창가를 뺀 바닥). 월드 경계의 반경
  /// 여유와 함께 적용한다. null이면 월드 전체.
  final Rect? walkArea;

  static bool _validSize(Size size) =>
      size.width.isFinite &&
      size.height.isFinite &&
      size.width > 0 &&
      size.height > 0;
}
