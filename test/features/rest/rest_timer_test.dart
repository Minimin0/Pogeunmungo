import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/rest/domain/rest_timer.dart';

void main() {
  test(
    'absolute end survives elapsed time and fires once on resume check',
    () async {
      var now = DateTime.utc(2026, 1, 1);
      var finished = 0;
      final timer = RestTimer(
        now: () => now,
        onFinished: () async => finished++,
      );
      timer.start(const Duration(minutes: 10));
      expect(timer.endsAt, DateTime.utc(2026, 1, 1, 0, 10));
      now = now.add(const Duration(minutes: 11));
      expect(timer.remaining, Duration.zero);
      await timer.check();
      await timer.check();
      expect(finished, 1);
      expect(timer.endsAt, isNull);
      expect(timer.completed, isTrue);
      timer.dispose();
    },
  );

  test('cancel clears the deadline and invalid durations are rejected', () {
    final timer = RestTimer(onFinished: () async {});
    expect(() => timer.start(Duration.zero), throwsArgumentError);
    timer.start(const Duration(minutes: 5));
    timer.cancel();
    expect(timer.endsAt, isNull);
    timer.dispose();
  });

  test(
    'pause keeps remaining time and resume sets a fresh absolute end',
    () async {
      var now = DateTime.utc(2026, 1, 1);
      var finished = 0;
      final timer = RestTimer(
        now: () => now,
        onFinished: () async => finished++,
      );
      timer.start(const Duration(minutes: 30));
      now = now.add(const Duration(minutes: 5));
      timer.pause();
      expect(timer.isPaused, isTrue);
      expect(timer.remaining, const Duration(minutes: 25));
      now = now.add(const Duration(hours: 1));
      await timer.check();
      expect(finished, 0);
      timer.resume();
      expect(timer.endsAt, now.add(const Duration(minutes: 25)));
      now = now.add(const Duration(minutes: 26));
      await timer.check();
      expect(finished, 1);
      expect(timer.completed, isTrue);
      timer.start(const Duration(minutes: 15));
      expect(timer.completed, isFalse);
      timer.pause();
      timer.cancel();
      expect(timer.isPaused, isFalse);
      expect(timer.remaining, Duration.zero);
      timer.dispose();
    },
  );
}
