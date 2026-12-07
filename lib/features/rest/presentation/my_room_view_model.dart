import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../audio/domain/audio_controller.dart';
import '../domain/lp_catalog.dart';

/// 창 풍경. F01은 계곡, F07은 산 보기다.
enum RoomView { valley, mountain }

/// 아래쪽 패널. [none]이면 LP 바(F01)나 재생 패널(F04)이 보인다.
enum RoomPanel { none, lpList, nature, volume }

/// 나만의 방(F01~F07, L03)의 상태. 소리는 앱이 공유하는 [AudioController]가 맡고
/// 여기서는 "무엇을 골랐는지"와 어느 패널이 열렸는지만 든다.
class MyRoomViewModel extends ChangeNotifier {
  MyRoomViewModel({required this.audio}) {
    audio.addListener(notifyListeners);
  }

  final AudioController audio;

  RoomView view = RoomView.valley;
  RoomPanel panel = RoomPanel.none;

  /// LP 목록에서 고른(아직 틀지 않았을 수 있는) LP.
  Lp? selectedLp;

  Lp? _lastLp;
  NatureSound? _lastNature;
  bool _disposed = false;

  AudioState get musicState => audio.stateOf(AudioChannel.music);
  AudioState get natureState => audio.stateOf(AudioChannel.nature);

  /// 지금 재생 중이거나 일시정지한 LP.
  Lp? get currentLp {
    final id = musicState.sourceId;
    if (id == null) return null;
    for (final lp in lpCatalog) {
      if (lp.asset == id) return lp;
    }
    return null;
  }

  bool get musicPlaying => musicState.phase == AudioPhase.playing;
  bool get musicPaused => musicState.phase == AudioPhase.paused;

  NatureSound? get currentNature {
    final id = natureState.sourceId;
    if (id == null) return null;
    for (final sound in natureSounds) {
      if (sound.asset == id) return sound;
    }
    return null;
  }

  /// 재생 실패(L03). 마지막으로 틀려던 소리가 있을 때만 알린다.
  bool get hasError =>
      (musicState.phase == AudioPhase.error && _lastLp != null) ||
      (natureState.phase == AudioPhase.error && _lastNature != null);

  void setView(RoomView value) {
    if (view == value) return;
    view = value;
    notifyListeners();
  }

  void openLpList() {
    panel = RoomPanel.lpList;
    selectedLp = currentLp;
    notifyListeners();
  }

  void openNature() {
    panel = RoomPanel.nature;
    notifyListeners();
  }

  void openVolume() {
    panel = RoomPanel.volume;
    notifyListeners();
  }

  void closePanel() {
    panel = RoomPanel.none;
    notifyListeners();
  }

  void selectLp(Lp lp) {
    selectedLp = lp;
    notifyListeners();
  }

  /// "이 LP 틀기". 고른 LP가 없으면 아무것도 하지 않는다.
  Future<void> playSelected() async {
    final lp = selectedLp;
    if (lp == null) return;
    panel = RoomPanel.none;
    notifyListeners();
    await _playLp(lp);
  }

  Future<void> _playLp(Lp lp) async {
    _lastLp = lp;
    await _guard(audio.play(AudioChannel.music, lp.asset));
  }

  Future<void> togglePause() => _guard(
    musicPlaying
        ? audio.pause(AudioChannel.music)
        : musicPaused
        ? audio.resume(AudioChannel.music)
        : currentLp != null
        ? audio.play(AudioChannel.music, currentLp!.asset)
        : Future<void>.value(),
  );

  /// 자연 소리 칩. 이미 켜진 소리를 다시 누르면 끈다.
  Future<void> toggleNature(NatureSound sound) async {
    panel = RoomPanel.nature;
    notifyListeners();
    if (currentNature == sound && natureState.phase != AudioPhase.error) {
      await _guard(audio.stop(AudioChannel.nature));
      return;
    }
    _lastNature = sound;
    await _guard(audio.play(AudioChannel.nature, sound.asset));
  }

  Future<void> setMusicVolume(double value) =>
      _guard(audio.setVolume(AudioChannel.music, value));

  Future<void> setNatureVolume(double value) =>
      _guard(audio.setVolume(AudioChannel.nature, value));

  bool get muted => musicState.muted;

  Future<void> setMuted(bool value) => _guard(audio.setMuted(value));

  /// L03 "다시 시도".
  Future<void> retry() async {
    final lp = _lastLp;
    final nature = _lastNature;
    if (musicState.phase == AudioPhase.error && lp != null) {
      await _playLp(lp);
    }
    if (natureState.phase == AudioPhase.error && nature != null) {
      await _guard(audio.play(AudioChannel.nature, nature.asset));
    }
  }

  /// L03 "다른 LP 고르기". 실패 상태를 지우고 목록을 연다.
  Future<void> chooseAnother() async {
    await _guard(audio.stop(AudioChannel.music));
    await _guard(audio.stop(AudioChannel.nature));
    _lastLp = null;
    _lastNature = null;
    openLpList();
  }

  Future<void> _guard(Future<void> action) async {
    // 실패는 AudioController 상태(L03)로 드러난다.
    try {
      await action;
    } catch (_) {}
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    audio.removeListener(notifyListeners);
    super.dispose();
  }
}
