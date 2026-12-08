import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../domain/audio_controller.dart';

class JustAudioPort implements AudioPort {
  static Future<void>? _sessionReady;

  /// 재생 카테고리 오디오 세션을 한 번만 설정한다. 화면 잠금 중 재생과
  /// 다른 앱 소리와의 인터럽션 처리에 필요하다. 실패해도 재생은 시도한다.
  static Future<void> _configureSession() => _sessionReady ??= () async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (_) {}
  }();

  AudioPlayer? _player;
  StreamSubscription<PlaybackEvent>? _subscription;

  AudioPlayer _ensurePlayer() {
    if (_player case final player?) return player;
    final player = _player = AudioPlayer();
    _subscription = player.playbackEventStream.listen(
      (_) {},
      onError: (Object error) {
        if (!_errors.isClosed) _errors.add(error);
      },
    );
    return player;
  }

  final _errors = StreamController<Object>.broadcast();
  String? _asset;
  double _volume = 1;

  @override
  Stream<Object> get errors => _errors.stream;

  @override
  bool get playing =>
      _player?.playing == true &&
      _player?.processingState != ProcessingState.completed;

  @override
  Future<void> load(String sourceId, {required bool loop}) async {
    await _configureSession();
    final player = _ensurePlayer();
    await player.setLoopMode(loop ? LoopMode.one : LoopMode.off);
    if (_asset == sourceId) {
      await player.seek(Duration.zero);
    } else {
      await player.setAsset(sourceId);
      _asset = sourceId;
    }
  }

  @override
  Future<void> play() async {
    // just_audio.play completes at playback end, so observe its later failure.
    unawaited(
      _ensurePlayer().play().catchError((Object error) {
        if (!_errors.isClosed) _errors.add(error);
      }),
    );
  }

  @override
  Future<void> pause() async {
    await _player?.pause();
  }

  @override
  Future<void> stop() async {
    await _player?.stop();
    _asset = null;
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
    if (_player case final player?) await player.setVolume(_volume);
  }

  @override
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _player?.dispose();
    await _errors.close();
  }
}
