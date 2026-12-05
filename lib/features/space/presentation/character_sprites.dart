import '../domain/space_movement.dart';

/// 4방향 대기·걷기 프레임 묶음. `<root>/idle_<방향>/00.png`와
/// `<root>/walk_<방향>/00..05.png` 구조를 따른다.
class CharacterSprites {
  const CharacterSprites({required this.root});

  /// 걷기 프레임 재생 속도(초당 프레임).
  static const walkFps = 10;

  /// 방향당 걷기 프레임 수.
  static const walkFrameCount = 6;

  final String root;

  /// 지금 그릴 프레임 경로. 서 있으면 [facing]의 대기 프레임이고, 걸으면
  /// [walkSeconds](걷기 시작 후 경과 시간)에 맞는 걷기 프레임이다.
  String frameFor({
    required Facing facing,
    required bool moving,
    required double walkSeconds,
  }) {
    if (!moving) return '$root/idle_${facing.name}/00.png';
    final index = (walkSeconds * walkFps).floor() % walkFrameCount;
    return '$root/walk_${facing.name}/0$index.png';
  }

  /// 존재·등록 점검용 전체 프레임 목록.
  List<String> get allFrames => [
    for (final facing in Facing.values) ...[
      '$root/idle_${facing.name}/00.png',
      for (var i = 0; i < walkFrameCount; i++)
        '$root/walk_${facing.name}/0$i.png',
    ],
  ];
}
