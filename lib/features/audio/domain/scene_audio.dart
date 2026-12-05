import 'dart:async';

import 'package:flutter/widgets.dart';

import 'audio_controller.dart';

/// 음악이 바뀌는 앱의 큰 장면. 화면 경로가 아니라 "어떤 분위기인가"로 나눈다.
enum AudioScene { shop, librarian, rest }

/// 장면에서 틀 소스. [nature]가 없으면 그 장면에서는 자연음을 끈다.
class SceneTrack {
  const SceneTrack({required this.music, this.nature});

  final String music;
  final String? nature;
}

/// 장면별 BGM과 자연음을 맡는다. 화면은 [enter]만 부르고, 음원 파일·전환·앱
/// 백그라운드 처리는 여기서 한다. 음량은 [AudioController]의 사용자 설정을
/// 그대로 쓴다(여기서 따로 저장하지 않는다).
///
/// - 같은 장면에 다시 들어가도 곡을 다시 시작하지 않는다.
/// - 곡이 재생 중이면 짧게 줄였다가(크로스페이드) 새 곡으로 바꾸고 사용자가 정한
///   음량으로 돌아온다. 전환 중 사용자가 음량을 바꾸면 그 값을 존중한다.
/// - 연속 요청은 순서대로 처리하되 마지막 장면만 남긴다.
/// - 앱이 백그라운드이면 소리를 내지 않고, 돌아오면 사용자가 멈추지 않은 채널만
///   이어서 튼다.
/// - 재생 실패는 예외가 아니라 [AudioController]의 오류 상태로 남는다.
class SceneAudio {
  SceneAudio(
    this._audio, {
    this.tracks = defaultTracks,
    this.crossfade = const Duration(milliseconds: 800),
  });

  /// 번들 음원 경로. 파일은 `tool/generate_scene_audio.py`가 만든다.
  static const defaultTracks = <AudioScene, SceneTrack>{
    AudioScene.shop: SceneTrack(music: 'assets/audio/music/shop_bgm.wav'),
    AudioScene.librarian: SceneTrack(
      music: 'assets/audio/music/librarian_bgm.wav',
    ),
    AudioScene.rest: SceneTrack(
      music: 'assets/audio/music/rest_music.wav',
      nature: 'assets/audio/music/rest_nature.wav',
    ),
  };

  final AudioController _audio;
  final Map<AudioScene, SceneTrack> tracks;
  final Duration crossfade;

  AudioScene? _target;
  AudioScene? _applied;
  bool _backgrounded = false;
  final _pausedByUs = <AudioChannel>{};
  Future<void> _queue = Future<void>.value();
  _Lifecycle? _lifecycle;

  /// 마지막으로 요청한 장면. 없으면 null.
  AudioScene? get current => _target;

  /// 앱 생명주기를 따라 [pauseForBackground]/[resumeFromBackground]를 부른다.
  void attach() {
    if (_lifecycle != null) return;
    final lifecycle = _Lifecycle(this);
    WidgetsBinding.instance.addObserver(lifecycle);
    _lifecycle = lifecycle;
  }

  void detach() {
    final lifecycle = _lifecycle;
    if (lifecycle == null) return;
    WidgetsBinding.instance.removeObserver(lifecycle);
    _lifecycle = null;
  }

  Future<void> enter(AudioScene scene) {
    _target = scene;
    return _enqueue(() async {
      if (_target != scene) return; // 더 최근 요청이 있다.
      if (_backgrounded) return; // 돌아오면 그때 튼다.
      await _apply(scene);
    });
  }

  /// 장면 음악과 자연음을 멈춘다(퇴장 등).
  Future<void> leave() {
    _target = null;
    return _enqueue(() async {
      if (_target != null) return;
      _pausedByUs.clear();
      _applied = null;
      await _safe(() => _audio.stop(AudioChannel.music));
      await _safe(() => _audio.stop(AudioChannel.nature));
    });
  }

  Future<void> pauseForBackground() => _enqueue(() async {
    _backgrounded = true;
    for (final channel in const [AudioChannel.music, AudioChannel.nature]) {
      if (_audio.stateOf(channel).phase == AudioPhase.playing) {
        _pausedByUs.add(channel);
        await _safe(() => _audio.pause(channel));
      }
    }
  });

  Future<void> resumeFromBackground() => _enqueue(() async {
    if (!_backgrounded) return;
    _backgrounded = false;
    final target = _target;
    if (target != null && target != _applied) {
      _pausedByUs.clear();
      await _apply(target);
      return;
    }
    for (final channel in _pausedByUs) {
      await _safe(() => _audio.resume(channel));
    }
    _pausedByUs.clear();
  });

  Future<void> _apply(AudioScene scene) async {
    final track = tracks[scene];
    if (track == null) {
      await _safe(() => _audio.stop(AudioChannel.music));
      await _safe(() => _audio.stop(AudioChannel.nature));
      _applied = scene;
      return;
    }
    final music = _audio.stateOf(AudioChannel.music);
    final healthy = music.phase != AudioPhase.error;
    if (_applied == scene && healthy) return;

    final switching =
        music.phase == AudioPhase.playing && music.sourceId != track.music;
    final base = music.volume;
    final half = crossfade ~/ 2;
    if (switching) {
      await _safe(() => _audio.fade(AudioChannel.music, 0, half));
    }
    await _safe(() => _audio.play(AudioChannel.music, track.music));
    if (switching &&
        base > 0 &&
        _audio.stateOf(AudioChannel.music).volume == 0) {
      await _safe(() => _audio.fade(AudioChannel.music, base, half));
    }

    final nature = track.nature;
    if (nature != null) {
      await _safe(() => _audio.play(AudioChannel.nature, nature));
    } else if (_audio.stateOf(AudioChannel.nature).phase != AudioPhase.idle) {
      await _safe(() => _audio.stop(AudioChannel.nature));
    }
    _applied = scene;
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _queue.then((_) => action());
    _queue = next.catchError((Object _) {});
    return next;
  }

  /// 음원 오류가 화면 흐름을 막지 않게 한다. 오류는 AudioState에 남는다.
  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {}
  }
}

class _Lifecycle with WidgetsBindingObserver {
  _Lifecycle(this._owner);

  final SceneAudio _owner;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_owner.resumeFromBackground());
    } else {
      unawaited(_owner.pauseForBackground());
    }
  }
}
