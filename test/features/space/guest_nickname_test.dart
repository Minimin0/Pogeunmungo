import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/guest_nickname.dart';

void main() {
  group('GuestNicknameGenerator', () {
    test('produces "<adjective> <noun>" from the curated lists', () {
      final generator = GuestNicknameGenerator(random: Random(1));

      final nickname = generator.next();
      final parts = nickname.split(' ');

      expect(parts, hasLength(2));
      expect(guestNicknameAdjectives, contains(parts[0]));
      expect(guestNicknameNouns, contains(parts[1]));
    });

    test('is deterministic for the same seed', () {
      final a = GuestNicknameGenerator(random: Random(42));
      final b = GuestNicknameGenerator(random: Random(42));

      expect(
        [for (var i = 0; i < 10; i++) a.next()],
        [for (var i = 0; i < 10; i++) b.next()],
      );
    });

    test('varies across draws', () {
      final generator = GuestNicknameGenerator(random: Random(7));
      final drawn = {for (var i = 0; i < 60; i++) generator.next()};

      expect(drawn.length, greaterThan(10));
    });

    test('works with the default random source', () {
      expect(GuestNicknameGenerator().next(), isNotEmpty);
    });

    test('offers enough distinct combinations', () {
      expect(guestNicknameAdjectives.length * guestNicknameNouns.length, 100);
    });

    test('every possible nickname fits the length limit and is clean', () {
      for (final adjective in guestNicknameAdjectives) {
        for (final noun in guestNicknameNouns) {
          final nickname = '$adjective $noun';

          expect(
            nickname.length,
            lessThanOrEqualTo(guestNicknameMaxLength),
            reason: nickname,
          );
          expect(nickname, nickname.trim(), reason: nickname);
          expect(nickname.contains('  '), isFalse, reason: nickname);
        }
      }
    });

    test('lists have no blanks or duplicates', () {
      for (final list in [guestNicknameAdjectives, guestNicknameNouns]) {
        expect(list.toSet().length, list.length);
        expect(list.every((w) => w.trim().isNotEmpty && w == w.trim()), isTrue);
      }
    });

    test('avoids the librarian name so guests are not confused with it', () {
      final all = [...guestNicknameAdjectives, ...guestNicknameNouns];

      expect(all.any((w) => w.contains('몽글')), isFalse);
    });
  });
}
