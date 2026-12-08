import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/audio/domain/audio_controller.dart';

void main() {
  late Map<AudioChannel, FakeAudioPort> ports;
  late AudioController controller;

  setUp(() {
    ports = {
      for (final channel in AudioChannel.values) channel: FakeAudioPort(),
    };
    controller = AudioController(ports);
  });

  tearDown(() async {
    await controller.disposeAudio();
  });

  test('loops remain independent and effects do not overlap', () async {
    await controller.play(AudioChannel.music, 'music-test');
    await controller.play(AudioChannel.nature, 'nature-test');
    expect(controller.stateOf(AudioChannel.music).phase, AudioPhase.playing);
    expect(controller.stateOf(AudioChannel.nature).sourceId, 'nature-test');
    expect(ports[AudioChannel.music]!.loop, isTrue);
    await controller.play(AudioChannel.effects, 'bell-test');
    await controller.play(AudioChannel.effects, 'page-test');
    expect(ports[AudioChannel.effects]!.loads, 1);
    expect(ports[AudioChannel.effects]!.loop, isFalse);
    await controller.pauseForInterruption();
    expect(controller.stateOf(AudioChannel.music).phase, AudioPhase.paused);
    expect(controller.stateOf(AudioChannel.nature).phase, AudioPhase.paused);
  });

  test('mute keeps settings and voice shares effect volume', () async {
    await controller.setVolume(AudioChannel.effects, 0.7);
    expect(controller.stateOf(AudioChannel.voice).volume, 0.7);
    await controller.setMuted(true);
    await controller.play(AudioChannel.voice, 'voice-test');
    expect(ports[AudioChannel.voice]!.loads, 0);
    expect(ports[AudioChannel.voice]!.volume, 0);
    await controller.setMuted(false);
    await controller.setVoiceSfxEnabled(false);
    await controller.play(AudioChannel.voice, 'voice-test');
    expect(ports[AudioChannel.voice]!.loads, 0);
    expect(controller.stateOf(AudioChannel.voice).volume, 0.7);
    expect(
      () => controller.setVolume(AudioChannel.music, double.nan),
      throwsRangeError,
    );
  });

  test('load and later playback errors become visible error state', () async {
    ports[AudioChannel.music]!.failLoad = true;
    await controller.play(AudioChannel.music, 'bad-test');
    expect(controller.stateOf(AudioChannel.music).phase, AudioPhase.error);
    expect(controller.stateOf(AudioChannel.music).sourceId, isNull);
    expect(controller.stateOf(AudioChannel.music).errorCode, 'audioFailure');
    await controller.play(AudioChannel.nature, 'nature-test');
    ports[AudioChannel.nature]!.emitError();
    await Future<void>.delayed(Duration.zero);
    expect(controller.stateOf(AudioChannel.nature).phase, AudioPhase.error);
    expect(controller.stateOf(AudioChannel.nature).sourceId, isNull);
  });

  test('user volume change cancels an in-flight fade', () async {
    final fading = controller.fade(
      AudioChannel.music,
      0,
      const Duration(milliseconds: 100),
    );
    await Future<void>.delayed(const Duration(milliseconds: 15));
    await controller.setVolume(AudioChannel.music, 0.8);
    await fading;
    expect(controller.stateOf(AudioChannel.music).volume, 0.8);
    expect(ports[AudioChannel.music]!.volume, 0.8);
    expect(
      () => controller.fade(AudioChannel.voice, 0, Duration.zero),
      throwsArgumentError,
    );
  });

  test(
    'fadeOutAndStopRest lowers volume gradually, stops, then restores',
    () async {
      await controller.setVolume(AudioChannel.music, 0.6);
      await controller.setVolume(AudioChannel.nature, 0.4);
      await controller.play(AudioChannel.music, 'music-test');
      await controller.play(AudioChannel.nature, 'nature-test');
      ports[AudioChannel.music]!.volumeLog.clear();

      await controller.fadeOutAndStopRest(
        fadeDuration: const Duration(milliseconds: 100),
      );

      final log = ports[AudioChannel.music]!.volumeLog;
      expect(log.length, greaterThan(3), reason: 'must step down, not jump');
      expect(log.first, lessThan(0.6));
      expect(log.contains(0.0), isTrue);
      for (var i = 1; i < log.length - 1; i++) {
        expect(log[i], lessThanOrEqualTo(log[i - 1]));
      }
      expect(controller.stateOf(AudioChannel.music).phase, AudioPhase.idle);
      expect(controller.stateOf(AudioChannel.nature).phase, AudioPhase.idle);
      // 다음 재생이 무음이 되지 않도록 원래 볼륨을 복원한다.
      expect(controller.stateOf(AudioChannel.music).volume, 0.6);
      expect(ports[AudioChannel.music]!.volume, 0.6);
      expect(controller.stateOf(AudioChannel.nature).volume, 0.4);
    },
  );

  test(
    'fadeOutAndStopRest keeps muted playback silent and ignores idle',
    () async {
      await controller.fadeOutAndStopRest(fadeDuration: Duration.zero);
      expect(controller.stateOf(AudioChannel.music).phase, AudioPhase.idle);
      await controller.setMuted(true);
      await controller.play(AudioChannel.music, 'music-test');
      await controller.fadeOutAndStopRest(fadeDuration: Duration.zero);
      expect(ports[AudioChannel.music]!.volume, 0);
    },
  );

  test('dispose releases all ports and rejects further playback', () async {
    await controller.play(AudioChannel.music, 'music-test');
    await controller.disposeAudio();
    expect(ports.values.every((port) => port.disposed), isTrue);
    expect(controller.stateOf(AudioChannel.music).phase, AudioPhase.disposed);
    expect(() => controller.play(AudioChannel.music, 'x'), throwsStateError);
  });
}

class FakeAudioPort implements AudioPort {
  final _errors = StreamController<Object>.broadcast();
  bool _playing = false;
  bool loop = false;
  bool failLoad = false;
  bool disposed = false;
  int loads = 0;
  double volume = 0.4;
  final volumeLog = <double>[];

  @override
  bool get playing => _playing;
  @override
  Stream<Object> get errors => _errors.stream;

  @override
  Future<void> load(String sourceId, {required bool loop}) async {
    if (failLoad) throw StateError('synthetic load failure');
    loads++;
    this.loop = loop;
  }

  @override
  Future<void> play() async => _playing = true;
  @override
  Future<void> pause() async => _playing = false;
  @override
  Future<void> stop() async => _playing = false;
  @override
  Future<void> setVolume(double value) async {
    volume = value;
    volumeLog.add(value);
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _errors.close();
  }

  void emitError() => _errors.add(StateError('synthetic playback failure'));
}
