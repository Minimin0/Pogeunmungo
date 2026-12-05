import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/space_movement.dart';
import 'package:pogeunmungo/features/space/presentation/character_sprites.dart';
import 'package:pogeunmungo/shared/assets/app_assets.dart';

void main() {
  const sprites = AppAssets.visitorSprites;

  test('서 있으면 방향별 대기 프레임을 쓴다', () {
    for (final facing in Facing.values) {
      expect(
        sprites.frameFor(facing: facing, moving: false, walkSeconds: 0),
        'assets/images/characters/animation/frames/visitor/idle_${facing.name}/00.png',
      );
    }
  });

  test('걸으면 방향별 걷기 프레임 6장을 순서대로 돈다', () {
    final seen = <String>[];
    for (var i = 0; i < 6; i++) {
      seen.add(
        sprites.frameFor(
          facing: Facing.left,
          moving: true,
          walkSeconds: i / CharacterSprites.walkFps + 0.001,
        ),
      );
    }
    expect(seen, [
      for (var i = 0; i < 6; i++)
        'assets/images/characters/animation/frames/visitor/walk_left/0$i.png',
    ]);
  });

  test('걷기 프레임은 처음으로 돌아가 반복한다', () {
    final first = sprites.frameFor(
      facing: Facing.up,
      moving: true,
      walkSeconds: 0,
    );
    final loop = sprites.frameFor(
      facing: Facing.up,
      moving: true,
      walkSeconds: 6 / CharacterSprites.walkFps + 0.001,
    );
    expect(loop, first);
  });

  test('걷기 시작은 항상 첫 프레임이다', () {
    expect(
      sprites.frameFor(facing: Facing.down, moving: true, walkSeconds: 0),
      endsWith('walk_down/00.png'),
    );
  });

  test('모든 프레임 파일이 존재한다', () {
    for (final path in sprites.allFrames) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    expect(sprites.allFrames, hasLength(28));
  });
}
