import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/depth.dart';

class Item {
  const Item(this.name, this.footY, [this.tie = 0]);

  final String name;
  final double footY;
  final int tie;
}

List<String> names(List<Item> items) => [for (final i in items) i.name];

void main() {
  group('sortByDepth', () {
    test('puts objects with a smaller foot y (farther) first', () {
      final sorted = sortByDepth<Item>(const [
        Item('front', 300),
        Item('back', 100),
        Item('middle', 200),
      ], footY: (i) => i.footY);

      expect(names(sorted), ['back', 'middle', 'front']);
    });

    test('keeps the original order for equal foot y (stable)', () {
      final sorted = sortByDepth<Item>(const [
        Item('a', 100),
        Item('b', 100),
        Item('c', 100),
        Item('d', 50),
      ], footY: (i) => i.footY);

      expect(names(sorted), ['d', 'a', 'b', 'c']);
    });

    test('breaks ties with the tie-break value before the original order', () {
      final sorted = sortByDepth<Item>(
        const [Item('a', 100, 2), Item('b', 100, 1), Item('c', 100, 1)],
        footY: (i) => i.footY,
        tieBreak: (i) => i.tie,
      );

      expect(names(sorted), ['b', 'c', 'a']);
    });

    test('stays stable for large lists where the plain sort is not', () {
      // 작은 리스트는 삽입 정렬이라 우연히 안정적이다. 크기를 키워야 보조 키가
      // 실제로 필요한지 가려진다.
      final items = [
        for (var i = 0; i < 400; i++) Item('n$i', (i * 7 % 5).toDouble()),
      ];
      final sorted = sortByDepth<Item>(items, footY: (i) => i.footY);

      for (var y = 0; y < 5; y++) {
        final sameY = [
          for (final item in sorted)
            if (item.footY == y) int.parse(item.name.substring(1)),
        ];
        expect(sameY, orderedEquals([...sameY]..sort()), reason: 'y=$y');
      }
      expect(
        sorted.map((i) => i.footY),
        orderedEquals([...sorted.map((i) => i.footY)]..sort()),
      );
    });

    test('is deterministic across repeated calls', () {
      const items = [
        Item('a', 10),
        Item('b', 10),
        Item('c', 5),
        Item('d', 10),
        Item('e', 5),
      ];
      final first = names(sortByDepth<Item>(items, footY: (i) => i.footY));

      for (var i = 0; i < 20; i++) {
        expect(names(sortByDepth<Item>(items, footY: (i) => i.footY)), first);
      }
    });

    test('returns a new list and does not modify the input', () {
      final input = [const Item('front', 300), const Item('back', 100)];
      final sorted = sortByDepth<Item>(input, footY: (i) => i.footY);

      expect(names(input), ['front', 'back']);
      expect(identical(sorted, input), isFalse);
    });

    test('handles empty and single-element input', () {
      expect(sortByDepth<Item>(const [], footY: (i) => i.footY), isEmpty);
      expect(
        names(
          sortByDepth<Item>(const [Item('only', 1)], footY: (i) => i.footY),
        ),
        ['only'],
      );
    });

    test('rejects a foot y that is not finite', () {
      for (final bad in [
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        expect(
          () => sortByDepth<Item>([
            const Item('ok', 1),
            Item('bad', bad),
          ], footY: (i) => i.footY),
          throwsArgumentError,
          reason: '$bad',
        );
      }
    });
  });

  group('depthScale', () {
    test('is the minimum at the back and the maximum at the front', () {
      expect(
        depthScale(footY: 0, worldHeight: 200, minScale: 0.6, maxScale: 1.2),
        closeTo(0.6, 1e-12),
      );
      expect(
        depthScale(footY: 200, worldHeight: 200, minScale: 0.6, maxScale: 1.2),
        closeTo(1.2, 1e-12),
      );
    });

    test('interpolates linearly in between', () {
      expect(
        depthScale(footY: 100, worldHeight: 200, minScale: 0.6, maxScale: 1.2),
        closeTo(0.9, 1e-12),
      );
    });

    test('clamps foot positions outside the world', () {
      expect(
        depthScale(footY: -50, worldHeight: 200, minScale: 0.6, maxScale: 1.2),
        closeTo(0.6, 1e-12),
      );
      expect(
        depthScale(footY: 999, worldHeight: 200, minScale: 0.6, maxScale: 1.2),
        closeTo(1.2, 1e-12),
      );
    });

    test('allows a constant scale when min equals max', () {
      expect(
        depthScale(footY: 80, worldHeight: 200, minScale: 1, maxScale: 1),
        1,
      );
    });

    test('rejects invalid arguments', () {
      expect(
        () => depthScale(footY: 1, worldHeight: 0, minScale: 1, maxScale: 1),
        throwsArgumentError,
      );
      expect(
        () => depthScale(footY: 1, worldHeight: 10, minScale: 0, maxScale: 1),
        throwsArgumentError,
      );
      expect(
        () => depthScale(footY: 1, worldHeight: 10, minScale: 1.2, maxScale: 1),
        throwsArgumentError,
      );
      expect(
        () => depthScale(
          footY: double.nan,
          worldHeight: 10,
          minScale: 1,
          maxScale: 1,
        ),
        throwsArgumentError,
      );
    });
  });
}
