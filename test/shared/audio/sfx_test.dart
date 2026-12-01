import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/shared/audio/sfx_id.dart';
import 'package:pogeunmungo/shared/audio/sfx_player.dart';
import 'package:pogeunmungo/shared/audio/sfx_scope.dart';

import '../../support/recording_sfx_player.dart';

void main() {
  group('SfxId', () {
    test('lists the effect sounds of the product spec F09', () {
      expect(SfxId.values.map((id) => id.name), [
        'doorBell',
        'footstep',
        'bookPlace',
        'cardAppear',
        'pageTurn',
        'shelveBook',
        'lpStart',
        'doorClose',
      ]);
    });
  });

  group('NoopSfxPlayer', () {
    test('ignores every sound without throwing', () {
      const player = NoopSfxPlayer();

      for (final id in SfxId.values) {
        expect(() => player.play(id), returnsNormally, reason: id.name);
      }
    });
  });

  group('SfxScope', () {
    testWidgets('falls back to a no-op player without a scope', (tester) async {
      late SfxPlayer found;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            found = SfxScope.of(context);
            return const SizedBox();
          },
        ),
      );

      expect(found, isA<NoopSfxPlayer>());
      expect(() => found.play(SfxId.doorBell), returnsNormally);
    });

    testWidgets('provides the injected player to descendants', (tester) async {
      final recorder = RecordingSfxPlayer();
      await tester.pumpWidget(
        SfxScope(
          player: recorder,
          child: Builder(
            builder: (context) {
              SfxScope.of(context).play(SfxId.pageTurn);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(recorder.played, [SfxId.pageTurn]);
    });

    testWidgets('the nearest scope wins', (tester) async {
      final outer = RecordingSfxPlayer();
      final inner = RecordingSfxPlayer();
      await tester.pumpWidget(
        SfxScope(
          player: outer,
          child: SfxScope(
            player: inner,
            child: Builder(
              builder: (context) {
                SfxScope.of(context).play(SfxId.footstep);
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      expect(inner.played, [SfxId.footstep]);
      expect(outer.played, isEmpty);
    });

    testWidgets('dependents rebuild when the player is replaced', (
      tester,
    ) async {
      final first = RecordingSfxPlayer();
      final second = RecordingSfxPlayer();
      var builds = 0;
      // 같은 child 인스턴스를 재사용해야 scope의 알림만으로 다시 빌드되는지 가려진다.
      final child = Builder(
        builder: (context) {
          builds++;
          SfxScope.of(context).play(SfxId.cardAppear);
          return const SizedBox();
        },
      );
      Widget app(SfxPlayer player) => SfxScope(player: player, child: child);

      await tester.pumpWidget(app(first));
      await tester.pumpWidget(app(second));

      expect(builds, 2);
      expect(first.played, [SfxId.cardAppear]);
      expect(second.played, [SfxId.cardAppear]);
    });

    testWidgets('does not rebuild dependents for the same player', (
      tester,
    ) async {
      final player = RecordingSfxPlayer();
      var builds = 0;
      final child = Builder(
        builder: (context) {
          builds++;
          SfxScope.of(context);
          return const SizedBox();
        },
      );
      Widget app() => SfxScope(player: player, child: child);

      await tester.pumpWidget(app());
      await tester.pumpWidget(app());

      expect(builds, 1);
    });
  });
}
