import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/heading.dart';
import 'package:pogeunmungo/features/space/domain/space_movement.dart';

void main() {
  group('Heading.fromDirection', () {
    test('8방향을 45도 구간으로 나눈다', () {
      final cases = {
        Offset(1, 0): Heading.right,
        Offset(1, 1): Heading.downRight,
        Offset(0, 1): Heading.down,
        Offset(-1, 1): Heading.downLeft,
        Offset(-1, 0): Heading.left,
        Offset(-1, -1): Heading.upLeft,
        Offset(0, -1): Heading.up,
        Offset(1, -1): Heading.upRight,
      };
      for (final entry in cases.entries) {
        expect(
          Heading.fromDirection(entry.key),
          entry.value,
          reason: '${entry.key}',
        );
      }
    });

    test('구간 경계 안쪽은 가까운 방향이다', () {
      expect(Heading.fromDirection(const Offset(1, 0.3)), Heading.right);
      expect(Heading.fromDirection(const Offset(1, 0.5)), Heading.downRight);
      expect(Heading.fromDirection(const Offset(0.3, -1)), Heading.up);
      expect(Heading.fromDirection(const Offset(-0.5, -1)), Heading.upLeft);
    });

    test('입력 크기와 무관하다', () {
      expect(
        Heading.fromDirection(const Offset(0.01, 0.01)),
        Heading.downRight,
      );
      expect(Heading.fromDirection(const Offset(300, 300)), Heading.downRight);
    });
  });

  group('Heading.sprite', () {
    test('상하좌우는 자기 방향 스프라이트를 쓴다', () {
      expect(Heading.up.sprite, Facing.up);
      expect(Heading.down.sprite, Facing.down);
      expect(Heading.left.sprite, Facing.left);
      expect(Heading.right.sprite, Facing.right);
    });

    test('대각선은 좌우 스프라이트를 쓴다', () {
      expect(Heading.upLeft.sprite, Facing.left);
      expect(Heading.downLeft.sprite, Facing.left);
      expect(Heading.upRight.sprite, Facing.right);
      expect(Heading.downRight.sprite, Facing.right);
    });
  });
}
