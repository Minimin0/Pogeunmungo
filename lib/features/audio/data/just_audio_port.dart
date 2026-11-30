import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../domain/audio_controller.dart';

class JustAudioPort implements AudioPort {
  JustAudioPort() : _player = AudioPlayer() {
    _subscription = _player.playbackEventStream.listen(
      (_) {},
      onError: (Object error) {
        if (!_errors.isClosed) _errors.add(error);
      },
    );
  }

  final AudioPlayer _player;
  final _errors = StreamController<Object>.broadcast();
  late final StreamSubscription<PlaybackEvent> _subscription;
  String? _asset;

  @override
  Stream<Object> get errors => _errors.stream;

  @override
  bool get playing =>
      _player.playing && _player.processingState != ProcessingState.completed;

  @override
  Future<void> load(String sourceId, {required bool loop}) async {
    await _player.setLoopMode(loop ? LoopMode.one : LoopMode.off);
    if (_asset == sourceId) {
      await _player.seek(Duration.zero);
    } else {
      await _player.setAsset(sourceId);
      _asset = sourceId;
    }
  }

  @override
  Future<void> play() async {
    // just_audio.play completes at playback end, so observe its later failure.
    unawaited(
      _player.play().catchError((Object error) {
        if (!_errors.isClosed) _errors.add(error);
      }),
    );
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    _asset = null;
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> dispose() async {
    await _subscription.cancel();
    await _player.dispose();
    await _errors.close();
  }
}
