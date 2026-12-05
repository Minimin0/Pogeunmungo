import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/audio/domain/audio_controller.dart';
import 'package:pogeunmungo/features/rest/domain/rest_timer.dart';
import 'package:pogeunmungo/features/rest/presentation/rest_page.dart';

void main() {
  testWidgets('separate LP layers rotate only while music is playing', (
    tester,
  ) async {
    final audio = AudioController({
      for (final channel in AudioChannel.values) channel: _Port(),
    });
    final timer = RestTimer(onFinished: audio.stopRest);
    addTearDown(() async {
      timer.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: RestPage(
          audio: audio,
          timer: timer,
          timerDuration: const Duration(minutes: 10),
          musicSourceId: 'synthetic-test-music',
        ),
      ),
    );
    expect(find.byKey(const Key('lp_disc')), findsOneWidget);
    expect(find.byKey(const Key('lp_label')), findsOneWidget);
    double turns() => tester
        .widget<RotationTransition>(find.byKey(const Key('lp_rotation')))
        .turns
        .value;
    expect(turns(), 0);
    await tester.tap(find.text('음악 재생'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(turns(), greaterThan(0));
    await tester.tap(find.text('음악 일시정지'));
    await tester.pump();
    final paused = turns();
    await tester.pump(const Duration(seconds: 1));
    expect(turns(), paused);
    await tester.tap(find.text('음악 정지'));
    await tester.pump();
    expect(turns(), 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}

class _Port implements AudioPort {
  @override
  bool get playing => false;
  @override
  Stream<Object> get errors => const Stream.empty();
  @override
  Future<void> load(String sourceId, {required bool loop}) async {}
  @override
  Future<void> play() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> dispose() async {}
}
