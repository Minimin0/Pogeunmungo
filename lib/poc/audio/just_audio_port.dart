import 'dart:async';

import 'package:just_audio/just_audio.dart';

import 'audio_coordinator.dart';

class JustAudioPort implements AudioPort {
  final AudioPlayer _player = AudioPlayer();
  String? _asset;

  @override
  bool get playing =>
      _player.playing && _player.processingState != ProcessingState.completed;

  @override
  Future<void> load(String asset, {required bool loop}) async {
    await _player.setLoopMode(loop ? LoopMode.one : LoopMode.off);
    if (_asset == asset) {
      await _player.seek(Duration.zero);
    } else {
      await _player.setAsset(asset);
      _asset = asset;
    }
  }

  @override
  Future<void> play() async {
    // just_audio.play() completes when playback ends; loops never complete.
    unawaited(_player.play());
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
  Future<void> dispose() => _player.dispose();
}
