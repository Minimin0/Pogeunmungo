/// 기준 월드 평면의 좌표. 기기 화면 크기와 무관한 고정 좌표계의 점이다.
/// 캐릭터 위치는 발 중심을 기준으로 한다.
class WorldPoint {
  const WorldPoint(this.x, this.y);

  final double x;
  final double y;

  bool get isFinite => x.isFinite && y.isFinite;

  @override
  bool operator ==(Object other) =>
      other is WorldPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'WorldPoint($x, $y)';
}

/// 현재 viewport의 픽셀 좌표.
class ScreenPoint {
  const ScreenPoint(this.dx, this.dy);

  final double dx;
  final double dy;

  bool get isFinite => dx.isFinite && dy.isFinite;

  @override
  bool operator ==(Object other) =>
      other is ScreenPoint && other.dx == dx && other.dy == dy;

  @override
  int get hashCode => Object.hash(dx, dy);

  @override
  String toString() => 'ScreenPoint($dx, $dy)';
}
