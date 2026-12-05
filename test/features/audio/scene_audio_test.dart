import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/audio/domain/audio_controller.dart';
import 'package:pogeunmungo/features/audio/domain/scene_audio.dart';

import 'audio_controller_test.dart' show FakeAudioPort;

const _tracks = {
  AudioScene.shop: SceneTrack(music: 'shop.wav'),
  AudioScene.librarian: SceneTrack(music: 'lib.wav'),
  AudioScene.rest: SceneTrack(music: 'rest.wav', nature: 'rain.wav'),
};
const _fast = Duration(milliseconds: 20);

void main() {
  late Map<AudioChannel, FakeAudioPort> ports;
  late AudioController audio;
  late SceneAudio scene;

  setUp(() {
    ports = {
      for (final channel in AudioChannel.values) channel: FakeAudioPort(),
    };
    audio = AudioController(ports);
    scene = SceneAudio(audio, tracks: _tracks, crossfade: _fast);
  });

  tearDown(() async {
    await audio.disposeAudio();
  });

  String? music() => audio.stateOf(AudioChannel.music).sourceId;
  String? nature() => audio.stateOf(AudioChannel.nature).sourceId;

  test('처음 들어가면 그 장면의 음악을 바로 튼다', () async {
    await scene.enter(AudioScene.shop);
    expect(music(), 'shop.wav');
    expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.playing);
    expect(scene.current, AudioScene.shop);
  });

  test('같은 장면에 다시 들어가도 음악을 다시 시작하지 않는다', () async {
    await scene.enter(AudioScene.shop);
    final loads = ports[AudioChannel.music]!.loads;
    await scene.enter(AudioScene.shop);
    expect(ports[AudioChannel.music]!.loads, loads);
  });

  test('장면이 바뀌면 음악이 바뀌고 음량은 사용자가 정한 값으로 돌아온다', () async {
    await audio.setVolume(AudioChannel.music, 0.7);
    await scene.enter(AudioScene.shop);
    await scene.enter(AudioScene.librarian);
    expect(music(), 'lib.wav');
    expect(audio.stateOf(AudioChannel.music).volume, closeTo(0.7, 1e-9));
    expect(ports[AudioChannel.music]!.volume, closeTo(0.7, 1e-9));
  });

  test('전환 중 사용자가 음량을 바꾸면 그 값을 덮어쓰지 않는다', () async {
    await audio.setVolume(AudioChannel.music, 0.8);
    await scene.enter(AudioScene.shop);
    final switching = scene.enter(AudioScene.librarian);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await audio.setVolume(AudioChannel.music, 0.2);
    await switching;
    expect(audio.stateOf(AudioChannel.music).volume, closeTo(0.2, 1e-9));
  });

  test('자연음이 있는 장면은 자연음도 틀고, 벗어나면 끈다', () async {
    await scene.enter(AudioScene.rest);
    expect(nature(), 'rain.wav');
    await scene.enter(AudioScene.shop);
    expect(nature(), isNull);
    expect(audio.stateOf(AudioChannel.nature).phase, AudioPhase.idle);
  });

  test('연달아 요청해도 마지막 장면의 음악만 남는다', () async {
    final a = scene.enter(AudioScene.shop);
    final b = scene.enter(AudioScene.librarian);
    final c = scene.enter(AudioScene.rest);
    await Future.wait([a, b, c]);
    expect(scene.current, AudioScene.rest);
    expect(music(), 'rest.wav');
    expect(nature(), 'rain.wav');
  });

  test('leave는 음악과 자연음을 멈춘다', () async {
    await scene.enter(AudioScene.rest);
    await scene.leave();
    expect(scene.current, isNull);
    expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.idle);
    expect(audio.stateOf(AudioChannel.nature).phase, AudioPhase.idle);
  });

  test('음소거 상태에서도 장면 음악은 소리 없이 이어진다', () async {
    await audio.setMuted(true);
    await scene.enter(AudioScene.shop);
    expect(ports[AudioChannel.music]!.volume, 0);
    await audio.setMuted(false);
    expect(ports[AudioChannel.music]!.volume, greaterThan(0));
  });

  test('재생에 실패해도 예외를 내지 않고 오류 상태로 남는다', () async {
    ports[AudioChannel.music]!.failLoad = true;
    await scene.enter(AudioScene.shop);
    expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.error);
    expect(scene.current, AudioScene.shop);
  });

  group('앱 백그라운드', () {
    test('백그라운드로 가면 재생 중이던 음악을 멈추고 돌아오면 이어 튼다', () async {
      await scene.enter(AudioScene.rest);
      await scene.pauseForBackground();
      expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.paused);
      expect(audio.stateOf(AudioChannel.nature).phase, AudioPhase.paused);
      await scene.resumeFromBackground();
      expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.playing);
      expect(audio.stateOf(AudioChannel.nature).phase, AudioPhase.playing);
    });

    test('사용자가 직접 멈춘 채널은 돌아와도 다시 켜지 않는다', () async {
      await scene.enter(AudioScene.rest);
      await audio.pause(AudioChannel.nature);
      await scene.pauseForBackground();
      await scene.resumeFromBackground();
      expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.playing);
      expect(audio.stateOf(AudioChannel.nature).phase, AudioPhase.paused);
    });

    test('백그라운드 중에 장면이 바뀌어도 돌아오면 새 장면 음악이 난다', () async {
      await scene.enter(AudioScene.shop);
      await scene.pauseForBackground();
      await scene.enter(AudioScene.librarian);
      await scene.resumeFromBackground();
      expect(music(), 'lib.wav');
      expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.playing);
    });

    test('두 번 연속 호출해도 안전하다', () async {
      await scene.enter(AudioScene.shop);
      await scene.pauseForBackground();
      await scene.pauseForBackground();
      await scene.resumeFromBackground();
      await scene.resumeFromBackground();
      expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.playing);
    });
  });
}
