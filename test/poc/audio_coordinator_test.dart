import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/poc/audio/audio_coordinator.dart';

class FakePort implements AudioPort {
  bool _playing = false;
  bool disposed = false;
  int loads = 0;
  int plays = 0;
  int stops = 0;
  double volume = 0;
  bool loop = false;
  Duration loadDelay = Duration.zero;

  void finish() => _playing = false;

  @override
  bool get playing => _playing;

  @override
  Future<void> load(String asset, {required bool loop}) async {
    if (loadDelay != Duration.zero) await Future<void>.delayed(loadDelay);
    loads++;
    this.loop = loop;
  }

  @override
  Future<void> play() async {
    plays++;
    _playing = true;
  }

  @override
  Future<void> pause() async {
    _playing = false;
  }

  @override
  Future<void> stop() async {
    stops++;
    _playing = false;
  }

  @override
  Future<void> setVolume(double value) async {
    volume = value;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

void main() {
  late Map<AudioChannel, FakePort> ports;
  late AudioCoordinator audio;

  setUp(() {
    ports = {for (final channel in AudioChannel.values) channel: FakePort()};
    audio = AudioCoordinator(ports);
  });

  tearDown(() async => audio.dispose());

  test(
    'music and nature start independently without duplicate playback',
    () async {
      await Future.wait([
        audio.playLoop(AudioChannel.music, 'music.wav'),
        audio.playLoop(AudioChannel.nature, 'nature.wav'),
      ]);
      expect(ports[AudioChannel.music]!.playing, isTrue);
      expect(ports[AudioChannel.nature]!.playing, isTrue);
      expect(ports[AudioChannel.music]!.loop, isTrue);
      await audio.playLoop(AudioChannel.music, 'music.wav');
      expect(ports[AudioChannel.music]!.loads, 1);
      expect(ports[AudioChannel.music]!.plays, 1);
    },
  );

  test('mute preserves channel volume and blocks repeated effects', () async {
    await audio.setVolume(AudioChannel.music, 0.7);
    await audio.playLoop(AudioChannel.music, 'music.wav');
    await audio.playEffect(AudioChannel.effects, 'page.wav');
    await audio.playEffect(AudioChannel.effects, 'page.wav');
    expect(ports[AudioChannel.effects]!.plays, 1);
    ports[AudioChannel.effects]!.finish();
    await audio.playEffect(AudioChannel.effects, 'page.wav');
    expect(ports[AudioChannel.effects]!.plays, 2);
    await audio.setMuted(true);
    expect(ports.values.every((port) => port.volume == 0), isTrue);
    expect(audio.volumeOf(AudioChannel.music), 0.7);
    await audio.playEffect(AudioChannel.voice, 'speech.wav');
    expect(ports[AudioChannel.voice]!.plays, 0);
    await audio.setMuted(false);
    expect(ports[AudioChannel.music]!.volume, 0.7);
  });

  test('pause, resume and dispose release all four ports', () async {
    await audio.playLoop(AudioChannel.music, 'music.wav');
    await audio.playLoop(AudioChannel.nature, 'nature.wav');
    await audio.pauseAll();
    expect(ports.values.every((port) => !port.playing), isTrue);
    await audio.resumeLoops();
    expect(ports[AudioChannel.music]!.playing, isTrue);
    expect(ports[AudioChannel.nature]!.playing, isTrue);
    await audio.dispose();
    expect(
      ports.values.every((port) => port.disposed && port.stops == 1),
      isTrue,
    );
    expect(
      () => audio.playLoop(AudioChannel.music, 'music.wav'),
      throwsStateError,
    );
  });

  test('new volume cancels in-flight fade and wins the race', () async {
    await audio.setVolume(AudioChannel.music, 1);
    final fading = audio.fade(
      AudioChannel.music,
      0,
      const Duration(milliseconds: 100),
    );
    await Future<void>.delayed(const Duration(milliseconds: 25));
    final latest = audio.setVolume(AudioChannel.music, 0.6);
    await Future.wait([fading, latest]);
    expect(audio.volumeOf(AudioChannel.music), 0.6);
    expect(ports[AudioChannel.music]!.volume, 0.6);
  });

  test('dispose waits for pending load and rejects invalid volume', () async {
    ports[AudioChannel.music]!.loadDelay = const Duration(milliseconds: 20);
    final playing = audio.playLoop(AudioChannel.music, 'music.wav');
    final disposal = audio.dispose();
    await Future.wait([playing, disposal]);
    expect(ports[AudioChannel.music]!.disposed, isTrue);
    expect(
      () => audio.setVolume(AudioChannel.music, double.nan),
      throwsRangeError,
    );
  });
}
