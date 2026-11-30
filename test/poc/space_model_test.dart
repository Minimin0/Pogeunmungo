import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/poc/space/space_model.dart';

void main() {
  test('cardinal and diagonal speed are frame independent', () {
    final cardinal = SpaceModel(position: const Offset(0.5, 0.7));
    cardinal.move(const Offset(1, 0), 0.1);
    expect(cardinal.position.dx, closeTo(0.532, 0.0001));
    expect(cardinal.facing, Facing.right);
    final repeated = SpaceModel(position: const Offset(0.5, 0.7));
    for (var i = 0; i < 10; i++) {
      repeated.move(const Offset(1, 0), 0.01);
    }
    expect(repeated.position.dx, closeTo(cardinal.position.dx, 0.0001));
    final left = SpaceModel(position: const Offset(0.5, 0.7));
    left.move(const Offset(-1, 0), 0.1);
    expect(left.position.dx, closeTo(0.468, 0.0001));
    expect(left.facing, Facing.left);
    final up = SpaceModel(position: const Offset(0.5, 0.7));
    up.move(const Offset(0, -1), 0.1);
    expect(up.position.dy, closeTo(0.668, 0.0001));
    expect(up.facing, Facing.up);
    final diagonal = SpaceModel(position: const Offset(0.5, 0.7));
    for (var i = 0; i < 10; i++) {
      diagonal.move(const Offset(1, 1), 0.01);
    }
    expect(
      (diagonal.position - const Offset(0.5, 0.7)).distance,
      closeTo(0.032, 0.0001),
    );
    expect(diagonal.facing, Facing.down);
  });

  test('world boundaries and shelves block fast movement', () {
    final edge = SpaceModel(position: const Offset(0.5, 0.7));
    edge.move(const Offset(0, 1), 5);
    expect(edge.position.dy, lessThanOrEqualTo(1 - SpaceModel.radius));
    final shelf = SpaceModel(position: const Offset(0.3, 0.6));
    shelf.move(const Offset(0, -1), 2);
    expect(shelf.position.dy, greaterThanOrEqualTo(0.47 + SpaceModel.radius));
    expect(shelf.canStandAt(const Offset(0.3, 0.38)), isFalse);
  });

  test('interaction is only available inside radius', () {
    final model = SpaceModel(position: const Offset(0.5, 0.34));
    expect(model.nearbyInteraction, isNull);
    model.position = const Offset(0.5, 0.3);
    expect(model.nearbyInteraction, '사서');
    model.position = const Offset(0.3, 0.52);
    expect(model.nearbyInteraction, '책장');
  });

  test('invalid movement values cannot corrupt position', () {
    final model = SpaceModel();
    model.move(const Offset(double.nan, 0), 1);
    model.move(const Offset(1, 0), double.infinity);
    expect(model.position, const Offset(0.5, 0.85));
  });
}
