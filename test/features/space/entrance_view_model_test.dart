import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/guest_nickname.dart';
import 'package:pogeunmungo/features/space/presentation/entrance_view_model.dart';

/// 정해 둔 순서대로 `nextInt` 값을 돌려주는 [Random](남으면 마지막 값을 반복).
class _SequenceRandom implements Random {
  _SequenceRandom(this._values);

  final List<int> _values;
  int _index = 0;

  @override
  int nextInt(int max) {
    final value =
        _values[_index < _values.length ? _index : _values.length - 1];
    _index++;
    return value % max;
  }

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}

EntranceViewModel _vm({int seed = 1}) =>
    EntranceViewModel(generator: GuestNicknameGenerator(random: Random(seed)));

void main() {
  group('nickname', () {
    test('starts with a generated "<adjective> <noun>" nickname', () {
      final vm = _vm();
      final parts = vm.nickname.split(' ');

      expect(parts, hasLength(2));
      expect(guestNicknameAdjectives, contains(parts[0]));
      expect(guestNicknameNouns, contains(parts[1]));
    });

    test('is the generator first draw', () {
      final expected = GuestNicknameGenerator(random: Random(7)).next();

      expect(_vm(seed: 7).nickname, expected);
    });

    test('reroll always gives a different nickname than the previous one', () {
      final vm = _vm();

      for (var i = 0; i < 200; i++) {
        final before = vm.nickname;
        vm.reroll();
        expect(vm.nickname, isNot(before), reason: 'draw $i');
      }
    });

    test('reroll draws again when the generator repeats the current one', () {
      // 뽑기 순서: (0,0) 시작 → (0,0) 반복 → (0,0) 반복 → (1,1)
      final vm = EntranceViewModel(
        generator: GuestNicknameGenerator(
          random: _SequenceRandom([0, 0, 0, 0, 0, 0, 1, 1]),
        ),
      );
      final first = vm.nickname;
      expect(first, '${guestNicknameAdjectives[0]} ${guestNicknameNouns[0]}');

      vm.reroll();

      expect(vm.nickname, isNot(first));
      expect(
        vm.nickname,
        '${guestNicknameAdjectives[1]} ${guestNicknameNouns[1]}',
      );
    });

    test('reroll notifies listeners once', () {
      final vm = _vm();
      var count = 0;
      vm.addListener(() => count++);

      vm.reroll();

      expect(count, 1);
    });

    test('works with the default generator', () {
      final vm = EntranceViewModel();

      expect(vm.nickname, isNotEmpty);
      vm.reroll();
      expect(vm.nickname, isNotEmpty);
    });
  });

  group('enter', () {
    test('returns the nickname once and marks the visit as entered', () {
      final vm = _vm();
      final nickname = vm.nickname;

      expect(vm.hasEntered, isFalse);
      expect(vm.enter(), nickname);
      expect(vm.hasEntered, isTrue);
    });

    test('a second enter returns nothing so a double tap enters once', () {
      final vm = _vm()..enter();

      expect(vm.enter(), isNull);
    });

    test('notifies listeners when entering', () {
      final vm = _vm();
      var count = 0;
      vm.addListener(() => count++);

      vm.enter();
      vm.enter();

      expect(count, 1);
    });

    test('the nickname is fixed after entering', () {
      final vm = _vm();
      final nickname = vm.nickname;
      vm.enter();

      vm.reroll();

      expect(vm.nickname, nickname);
    });
  });

  group('dispose', () {
    test('can be disposed twice and later calls do nothing', () {
      final vm = _vm();
      final nickname = vm.nickname;

      vm.dispose();

      expect(() => vm.dispose(), returnsNormally);
      expect(() => vm.reroll(), returnsNormally);
      expect(vm.nickname, nickname);
      expect(vm.enter(), isNull);
    });
  });
}
