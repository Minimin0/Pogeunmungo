import 'dart:async';

import 'package:flutter/foundation.dart';

enum AudioChannel { music, nature, effects, voice }

enum AudioPhase { idle, loading, playing, paused, error, disposed }

class AudioState {
  const AudioState({
    required this.channel,
    required this.phase,
    required this.volume,
    required this.muted,
    required this.loop,
    this.sourceId,
    this.errorCode,
    this.endsAt,
  });

  final AudioChannel channel;
  final AudioPhase phase;
  final double volume;
  final bool muted;
  final bool loop;
  final String? sourceId;
  final String? errorCode;
  final DateTime? endsAt;
}

abstract interface class AudioPort {
  bool get playing;
  Stream<Object> get errors;
  Future<void> load(String sourceId, {required bool loop});
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> setVolume(double volume);
  Future<void> dispose();
}

class AudioController extends ChangeNotifier {
  AudioController(this._ports)
    : assert(_ports.length == AudioChannel.values.length),
      _pending = {
        for (final channel in AudioChannel.values)
          channel: Future<void>.value(),
      },
      _volume = {for (final channel in AudioChannel.values) channel: 0.4},
      _epoch = {for (final channel in AudioChannel.values) channel: 0},
      _phase = {
        for (final channel in AudioChannel.values) channel: AudioPhase.idle,
      } {
    for (final channel in AudioChannel.values) {
      _subscriptions.add(
        _ports[channel]!.errors.listen((_) {
          if (_closed) return;
          _source.remove(channel);
          _setPhase(channel, AudioPhase.error, errorCode: 'audioFailure');
          unawaited(
            _run(channel, _ports[channel]!.stop).catchError((Object _) {}),
          );
        }),
      );
    }
  }

  final Map<AudioChannel, AudioPort> _ports;
  final Map<AudioChannel, Future<void>> _pending;
  final Map<AudioChannel, double> _volume;
  final Map<AudioChannel, int> _epoch;
  final Map<AudioChannel, AudioPhase> _phase;
  final Map<AudioChannel, String> _source = {};
  final Map<AudioChannel, String> _error = {};
  final _subscriptions = <StreamSubscription<Object>>[];
  bool _muted = false;
  bool voiceSfxEnabled = true;
  bool _closed = false;
  DateTime? _endsAt;

  DateTime? get endsAt => _endsAt;

  void setEndsAt(DateTime? value) {
    _endsAt = value?.toUtc();
    notifyListeners();
  }

  AudioState stateOf(AudioChannel channel) => AudioState(
    channel: channel,
    phase: _phase[channel]!,
    volume: _volume[channel]!,
    muted: _muted,
    loop: channel == AudioChannel.music || channel == AudioChannel.nature,
    sourceId: _source[channel],
    errorCode: _error[channel],
    endsAt: channel == AudioChannel.music || channel == AudioChannel.nature
        ? _endsAt
        : null,
  );

  Future<void> play(AudioChannel channel, String sourceId) {
    if (sourceId.isEmpty) throw ArgumentError.value(sourceId, 'sourceId');
    return _run(channel, () async {
      final port = _ports[channel]!;
      final loop =
          channel == AudioChannel.music || channel == AudioChannel.nature;
      if ((_muted && !loop) ||
          (channel == AudioChannel.voice && !voiceSfxEnabled)) {
        return;
      }
      if (!loop && port.playing) return;
      if (_source[channel] == sourceId && port.playing) return;
      _setPhase(channel, AudioPhase.loading);
      try {
        await port.load(sourceId, loop: loop);
        await port.setVolume(_muted ? 0 : _volume[channel]!);
        await port.play();
        _source[channel] = sourceId;
        _setPhase(channel, AudioPhase.playing);
      } catch (_) {
        _source.remove(channel);
        _setPhase(channel, AudioPhase.error, errorCode: 'audioFailure');
        try {
          await port.stop();
        } catch (_) {}
      }
    });
  }

  Future<void> pause(AudioChannel channel) {
    _epoch[channel] = _epoch[channel]! + 1;
    return _run(channel, () async {
      if (_phase[channel] != AudioPhase.playing) return;
      await _ports[channel]!.pause();
      _setPhase(channel, AudioPhase.paused);
    });
  }

  Future<void> resume(AudioChannel channel) => _run(channel, () async {
    if (_phase[channel] != AudioPhase.paused) return;
    await _ports[channel]!.play();
    _setPhase(channel, AudioPhase.playing);
  });

  Future<void> stop(AudioChannel channel) {
    _epoch[channel] = _epoch[channel]! + 1;
    return _run(channel, () async {
      await _ports[channel]!.stop();
      _source.remove(channel);
      _setPhase(channel, AudioPhase.idle);
    });
  }

  Future<void> setVolume(AudioChannel channel, double value) {
    if (!value.isFinite || value < 0 || value > 1) {
      throw RangeError.range(value, 0, 1, 'volume');
    }
    final channels =
        channel == AudioChannel.effects || channel == AudioChannel.voice
        ? [AudioChannel.effects, AudioChannel.voice]
        : [channel];
    for (final target in channels) {
      _epoch[target] = _epoch[target]! + 1;
      _volume[target] = value;
    }
    notifyListeners();
    return Future.wait(
      channels.map(
        (target) =>
            _run(target, () => _ports[target]!.setVolume(_muted ? 0 : value)),
      ),
    ).then((_) {});
  }

  Future<void> setVoiceSfxEnabled(bool value) async {
    voiceSfxEnabled = value;
    notifyListeners();
    if (!value) await stop(AudioChannel.voice);
  }

  Future<void> setMuted(bool value) async {
    _muted = value;
    for (final channel in AudioChannel.values) {
      _epoch[channel] = _epoch[channel]! + 1;
    }
    notifyListeners();
    await Future.wait(
      AudioChannel.values.map(
        (channel) => _run(
          channel,
          () => _ports[channel]!.setVolume(value ? 0 : _volume[channel]!),
        ),
      ),
    );
  }

  Future<void> pauseForInterruption() =>
      Future.wait(AudioChannel.values.map(pause));

  Future<void> stopRest() =>
      Future.wait([stop(AudioChannel.music), stop(AudioChannel.nature)]);

  /// 수면 타이머 종료용. 재생 중인 음악·자연음을 [fadeDuration] 동안 서서히
  /// 줄인 뒤 정지하고, 다음 재생이 무음이 되지 않도록 원래 볼륨을 복원한다.
  Future<void> fadeOutAndStopRest({
    Duration fadeDuration = const Duration(seconds: 10),
  }) async {
    const rest = [AudioChannel.music, AudioChannel.nature];
    final original = {for (final c in rest) c: _volume[c]!};
    final playing = rest.where((c) => _phase[c] == AudioPhase.playing);
    await Future.wait(playing.map((c) => fade(c, 0, fadeDuration)));
    await stopRest();
    for (final c in rest) {
      _volume[c] = original[c]!;
    }
    notifyListeners();
    await Future.wait(
      rest.map(
        (c) => _run(c, () => _ports[c]!.setVolume(_muted ? 0 : original[c]!)),
      ),
    );
  }

  Future<void> fade(AudioChannel channel, double target, Duration duration) {
    if (channel != AudioChannel.music && channel != AudioChannel.nature) {
      throw ArgumentError.value(channel, 'channel');
    }
    if (!target.isFinite || target < 0 || target > 1 || duration.isNegative) {
      throw ArgumentError('Invalid fade');
    }
    final epoch = _epoch[channel] = _epoch[channel]! + 1;
    final start = _volume[channel]!;
    final steps = duration == Duration.zero ? 1 : 10;
    return _run(channel, () async {
      for (var step = 1; step <= steps; step++) {
        if (epoch != _epoch[channel]) return;
        if (duration != Duration.zero) {
          await Future<void>.delayed(duration ~/ steps);
        }
        if (epoch != _epoch[channel]) return;
        final value = start + (target - start) * step / steps;
        _volume[channel] = value;
        await _ports[channel]!.setVolume(_muted ? 0 : value);
        notifyListeners();
      }
    });
  }

  Future<void> _run(AudioChannel channel, Future<void> Function() action) {
    if (_closed) throw StateError('AudioController is disposed');
    final result = _pending[channel]!.then((_) => action()).catchError((
      Object error,
    ) {
      _source.remove(channel);
      _setPhase(channel, AudioPhase.error, errorCode: 'audioFailure');
      throw error;
    });
    _pending[channel] = result.catchError((Object _) {});
    return result;
  }

  void _setPhase(AudioChannel channel, AudioPhase value, {String? errorCode}) {
    _phase[channel] = value;
    if (errorCode == null) {
      _error.remove(channel);
    } else {
      _error[channel] = errorCode;
    }
    notifyListeners();
  }

  Future<void> disposeAudio() async {
    if (_closed) return;
    _closed = true;
    for (final channel in AudioChannel.values) {
      _epoch[channel] = _epoch[channel]! + 1;
    }
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await Future.wait(_pending.values);
    var cleanupFailed = false;
    for (final channel in AudioChannel.values) {
      try {
        await _ports[channel]!.stop();
      } catch (_) {
        cleanupFailed = true;
      }
      try {
        await _ports[channel]!.dispose();
      } catch (_) {
        cleanupFailed = true;
      }
      _source.remove(channel);
      _phase[channel] = AudioPhase.disposed;
    }
    notifyListeners();
    super.dispose();
    if (cleanupFailed) throw StateError('Audio cleanup failed');
  }
}
