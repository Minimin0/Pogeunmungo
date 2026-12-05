import 'dart:math' as math;
import 'dart:ui';

import 'space_movement.dart';

/// 캐릭터가 향하는 8방향. 화면 좌표(아래가 +y) 기준이다.
enum Heading {
  right,
  downRight,
  down,
  downLeft,
  left,
  upLeft,
  up,
  upRight;

  /// [direction](영 벡터 아님)을 45도 구간으로 나눠 가장 가까운 방향을 고른다.
  factory Heading.fromDirection(Offset direction) {
    final angle = math.atan2(direction.dy, direction.dx); // -pi..pi
    final sector = (angle / (math.pi / 4)).round() % 8;
    return values[sector < 0 ? sector + 8 : sector];
  }

  /// 이 방향을 그릴 4방향 스프라이트. 에셋에 대각선 프레임이 없어 대각선은
  /// 좌우 프레임을 쓴다(위·아래 프레임은 몸이 정면·뒷면이라 옆으로 가는 대각선에
  /// 어색하다).
  Facing get sprite => switch (this) {
    Heading.up => Facing.up,
    Heading.down => Facing.down,
    Heading.left || Heading.upLeft || Heading.downLeft => Facing.left,
    Heading.right || Heading.upRight || Heading.downRight => Facing.right,
  };
}
