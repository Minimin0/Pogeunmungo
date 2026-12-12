import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/audio/domain/audio_controller.dart';
import 'package:pogeunmungo/features/rest/domain/rest_timer.dart';
import 'package:pogeunmungo/features/rest/presentation/rest_page.dart';

void main() {
  testWidgets(
    'personal room keeps its background and starts silent on a small phone',
    (tester) async {
      tester.view.physicalSize = const Size(390, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final audio = AudioController({
        for (final channel in AudioChannel.values) channel: FakeRestPort(),
      });
      final timer = RestTimer(onFinished: () async {});
      await tester.pumpWidget(
        MaterialApp(
          home: RestPage(
            audio: audio,
            timer: timer,
            timerDuration: const Duration(minutes: 15),
            backgroundAsset: 'assets/guest_journey/rest_room.png',
          ),
        ),
      );
      expect(find.text('나만의 방'), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.text('아직 선택한 LP가 없어요.'), findsOneWidget);
      expect(
        tester.widget<Image>(find.byType(Image).first).image,
        const AssetImage('assets/guest_journey/rest_room.png'),
      );
      expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.idle);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      timer.dispose();
    },
  );

  testWidgets('rest controls work with synthetic sources and absolute timer', (
    tester,
  ) async {
    final ports = {
      for (final channel in AudioChannel.values) channel: FakeRestPort(),
    };
    final audio = AudioController(ports);
    final timer = RestTimer(
      onFinished: () async {
        await audio.stopRest();
        audio.setEndsAt(null);
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RestPage(
          audio: audio,
          timer: timer,
          timerDuration: const Duration(minutes: 15),
          natureSourceId: 'synthetic-nature',
        ),
      ),
    );
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, '음악 재생'))
          .onPressed,
      isNull,
    );
    expect(find.widgetWithText(ChoiceChip, '60분'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '15분'))
          .selected,
      isTrue,
    );
    await tester.ensureVisible(find.text('자연음 재생'));
    await tester.pump();
    await tester.tap(find.text('자연음 재생'));
    await tester.pump();
    expect(audio.stateOf(AudioChannel.nature).phase, AudioPhase.playing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(audio.stateOf(AudioChannel.nature).phase, AudioPhase.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(audio.stateOf(AudioChannel.nature).phase, AudioPhase.paused);
    await tester.tap(find.text('자연음 재생'));
    await tester.pump();
    await tester.tap(find.text('자연음 정지'));
    await tester.pump();
    expect(audio.stateOf(AudioChannel.nature).phase, AudioPhase.idle);
    await tester.scrollUntilVisible(find.text('타이머 시작'), 200);
    await tester.ensureVisible(find.text('30분'));
    await tester.pump();
    await tester.tap(find.text('30분'));
    await tester.pump();
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '30분'))
          .selected,
      isTrue,
    );
    await tester.ensureVisible(find.text('타이머 시작'));
    await tester.pump();
    await tester.tap(find.text('타이머 시작'));
    await tester.pump();
    expect(audio.endsAt, timer.endsAt);
    expect(timer.remaining.inMinutes, 29);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '30분'))
          .onSelected,
      isNull,
    );
    await tester.ensureVisible(find.text('타이머 일시정지'));
    await tester.pump();
    await tester.tap(find.text('타이머 일시정지'));
    await tester.pump();
    expect(timer.isPaused, isTrue);
    expect(audio.endsAt, isNull);
    await tester.ensureVisible(find.text('타이머 재개'));
    await tester.pump();
    await tester.tap(find.text('타이머 재개'));
    await tester.pump();
    expect(timer.isPaused, isFalse);
    expect(audio.endsAt, timer.endsAt);
    await tester.scrollUntilVisible(find.text('타이머 취소'), 200);
    await tester.ensureVisible(find.text('타이머 취소'));
    await tester.pump();
    await tester.tap(find.text('타이머 취소'));
    await tester.pump();
    expect(timer.endsAt, isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    timer.dispose();
  });
}

class FakeRestPort implements AudioPort {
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
