import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/shared/assets/app_assets.dart';

void main() {
  test('every declared asset file exists', () {
    for (final path in AppAssets.all) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  test('every declared asset is covered by a pubspec asset directory', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final registered = RegExp(r'^\s*-\s+(assets/\S+/)\s*$', multiLine: true)
        .allMatches(pubspec)
        .map((m) => m.group(1)!)
        .toList();
    for (final path in AppAssets.all) {
      final dir = path.substring(0, path.lastIndexOf('/') + 1);
      expect(registered, contains(dir), reason: '$path 의 폴더가 등록되지 않았다');
    }
  });

  group('substituteCoverFor', () {
    const id = '11111111-1111-4111-8111-111111111111';

    test('같은 도서는 늘 같은 대체 표지를 받는다', () {
      expect(
        AppAssets.substituteCoverFor(id),
        AppAssets.substituteCoverFor(id),
      );
    });

    test('항상 등록된 대체 표지 중 하나이다', () {
      for (var i = 0; i < 50; i++) {
        final cover = AppAssets.substituteCoverFor('book-$i');
        expect(AppAssets.substituteCovers, contains(cover));
      }
    });

    test('여러 도서가 서로 다른 대체 표지로 나뉜다', () {
      final covers = {
        for (var i = 0; i < 50; i++) AppAssets.substituteCoverFor('book-$i'),
      };
      expect(covers.length, greaterThan(3));
    });

    test('대체 표지는 7종이다', () {
      expect(AppAssets.substituteCovers, hasLength(7));
    });
  });
}
