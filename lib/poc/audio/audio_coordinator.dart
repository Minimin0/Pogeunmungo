import 'dart:async';

enum AudioChannel { music, nature, effects, voice }

abstract class AudioPort {
  bool get playing;
  Future<void> load(String asset, {required bool loop});
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> setVolume(double volume);
  Future<void> dispose();
}

/// POC-only channel control. The product audio contract is still open.
class AudioCoordinator {
  AudioCoordinator(this._ports)
    : assert(_ports.length == AudioChannel.values.length),
      _pending = {
        for (final channel in AudioChannel.values)
          channel: Future<void>.value(),
      },
      _volume = {for (final channel in AudioChannel.values) channel: 0.4},
      _epoch = {for (final channel in AudioChannel.values) channel: 0};

  final Map<AudioChannel, AudioPort> _ports;
  final Map<AudioChannel, Future<void>> _pending;
  final Map<AudioChannel, double> _volume;
  final Map<AudioChannel, int> _epoch;
  final Map<AudioChannel, String> _source = {};
  bool _muted = false;
  bool _closed = false;

  bool get muted => _muted;
  double volumeOf(AudioChannel channel) => _volume[channel]!;
  bool playing(AudioChannel channel) => _ports[channel]!.playing;

  Future<void> _run(AudioChannel channel, Future<void> Function() action) {
    if (_closed) throw StateError('AudioCoordinator is disposed');
    final result = _pending[channel]!.then((_) => action());
    _pending[channel] = result.catchError((Object _) {});
    return result;
  }

  Future<void> playLoop(AudioChannel channel, String asset) {
    if (channel != AudioChannel.music && channel != AudioChannel.nature) {
      throw ArgumentError.value(channel, 'channel', 'not a loop channel');
    }
    return _run(channel, () async {
      final port = _ports[channel]!;
      if (_source[channel] == asset && port.playing) return;
      await port.load(asset, loop: true);
      _source[channel] = asset;
      await port.setVolume(_muted ? 0 : _volume[channel]!);
      await port.play();
    });
  }

  Future<void> playEffect(AudioChannel channel, String asset) {
    if (channel != AudioChannel.effects && channel != AudioChannel.voice) {
      throw ArgumentError.value(channel, 'channel', 'not an effect channel');
    }
    return _run(channel, () async {
      final port = _ports[channel]!;
      if (port.playing || _muted) return;
      await port.load(asset, loop: false);
      _source[channel] = asset;
      await port.setVolume(_volume[channel]!);
      await port.play();
    });
  }

  Future<void> stop(AudioChannel channel) {
    _epoch[channel] = _epoch[channel]! + 1;
    return _run(channel, () async {
      await _ports[channel]!.stop();
      _source.remove(channel);
    });
  }

  Future<void> setVolume(AudioChannel channel, double value) {
    if (!value.isFinite || value < 0 || value > 1) {
      throw RangeError.range(value, 0, 1, 'volume');
    }
    _epoch[channel] = _epoch[channel]! + 1;
    _volume[channel] = value;
    return _run(channel, () => _ports[channel]!.setVolume(_muted ? 0 : value));
  }

  Future<void> setMuted(bool muted) {
    _muted = muted;
    for (final channel in AudioChannel.values) {
      _epoch[channel] = _epoch[channel]! + 1;
    }
    return Future.wait(
      AudioChannel.values.map(
        (channel) => _run(
          channel,
          () => _ports[channel]!.setVolume(muted ? 0 : _volume[channel]!),
        ),
      ),
    );
  }

  Future<void> pauseAll() => Future.wait(
    AudioChannel.values.map((channel) {
      _epoch[channel] = _epoch[channel]! + 1;
      return _run(channel, _ports[channel]!.pause);
    }),
  );

  Future<void> resumeLoops() => Future.wait(
    [AudioChannel.music, AudioChannel.nature]
        .where(_source.containsKey)
        .map((channel) => _run(channel, _ports[channel]!.play)),
  );

  Future<void> fade(AudioChannel channel, double target, Duration duration) {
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
      }
    });
  }

  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    for (final channel in AudioChannel.values) {
      _epoch[channel] = _epoch[channel]! + 1;
    }
    await Future.wait(_pending.values);
    await Future.wait(
      _ports.values.map((port) async {
        await port.stop();
        await port.dispose();
      }),
    );
    _source.clear();
  }
}
