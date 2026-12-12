/// 발 위치(y) 기준 깊이 정렬. 화면 뒤쪽(y가 작음)부터 앞쪽 순으로 그리도록
/// 정렬한 **새 리스트**를 돌려준다.
///
/// 동률은 [tieBreak] 값, 그다음 입력 순서로 고정하므로 같은 입력은 항상 같은
/// 순서가 된다. 유한하지 않은 [footY]는 [ArgumentError].
List<T> sortByDepth<T>(
  Iterable<T> items, {
  required double Function(T item) footY,
  int Function(T item)? tieBreak,
}) {
  final entries = <_DepthEntry<T>>[];
  var index = 0;
  for (final item in items) {
    final y = footY(item);
    if (!y.isFinite) {
      throw ArgumentError.value(y, 'footY', '유한한 값이어야 합니다');
    }
    entries.add(_DepthEntry(item, y, tieBreak?.call(item) ?? 0, index++));
  }
  entries.sort((a, b) {
    // compareTo는 -0.0과 0.0을 다르게 보므로 직접 비교한다.
    if (a.footY != b.footY) return a.footY < b.footY ? -1 : 1;
    if (a.tie != b.tie) return a.tie < b.tie ? -1 : 1;
    return a.index.compareTo(b.index);
  });
  return [for (final entry in entries) entry.item];
}

class _DepthEntry<T> {
  const _DepthEntry(this.item, this.footY, this.tie, this.index);

  final T item;
  final double footY;
  final int tie;
  final int index;
}

/// 원근감 배율. 월드 뒤쪽(`footY = 0`)은 [minScale], 앞쪽(`footY = worldHeight`)은
/// [maxScale]이고 그 사이는 선형 보간한다. 월드 밖의 [footY]는 범위로 자른다.
///
/// 배율 값은 디자인 확인 후 정하므로 호출 측이 넘긴다.
double depthScale({
  required double footY,
  required double worldHeight,
  required double minScale,
  required double maxScale,
}) {
  if (!footY.isFinite) {
    throw ArgumentError.value(footY, 'footY', '유한한 값이어야 합니다');
  }
  if (!worldHeight.isFinite || worldHeight <= 0) {
    throw ArgumentError.value(worldHeight, 'worldHeight', '유한한 양수여야 합니다');
  }
  if (!minScale.isFinite || minScale <= 0) {
    throw ArgumentError.value(minScale, 'minScale', '유한한 양수여야 합니다');
  }
  if (!maxScale.isFinite || maxScale < minScale) {
    throw ArgumentError.value(maxScale, 'maxScale', 'minScale 이상이어야 합니다');
  }
  final t = (footY / worldHeight).clamp(0.0, 1.0);
  return minScale + (maxScale - minScale) * t;
}
