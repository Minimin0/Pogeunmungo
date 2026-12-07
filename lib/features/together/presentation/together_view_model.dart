import 'package:flutter/foundation.dart';

import '../../audio/domain/audio_controller.dart';
import '../domain/together_room.dart';

enum TogetherPhase { entry, room }

enum TogetherReaction { none, hearts, nods }

class TogetherViewModel extends ChangeNotifier {
  TogetherViewModel({
    required this.audio,
    required this.nickname,
    TogetherRoomSource source = const LocalTogetherRoomSource(),
  }) : _source = source,
       _hearts = source.heartsReceived;

  final AudioController audio;
  final TogetherRoomSource _source;
  final String nickname;

  TogetherPhase _phase = TogetherPhase.entry;
  bool _rosterOpen = false;
  bool _soundOn = true;
  bool _nodding = false;
  bool _disposed = false;
  int _hearts;
  int _heartTaps = 0;
  TogetherReaction _reaction = TogetherReaction.none;

  TogetherPhase get phase => _phase;
  bool get rosterOpen => _rosterOpen;
  bool get soundOn => _soundOn;
  bool get nodding => _nodding;
  int get hearts => _hearts;

  /// 내가 하트를 누른 횟수. 누를 때마다 내 캐릭터 머리 위에 하트가 하나씩 뜬다.
  int get heartTaps => _heartTaps;
  TogetherReaction get reaction => _reaction;
  TogetherTrack get track => _source.track;
  List<TogetherParticipant> get participants => _source.participants(nickname);
  int get participantCount => participants.length;
  int get noddingCount => _source.othersNodding + (_nodding ? 1 : 0);

  Future<void> enter() async {
    if (_phase == TogetherPhase.room) return;
    _phase = TogetherPhase.room;
    notifyListeners();
    await _play();
  }

  Future<void> toggleSound() async {
    _soundOn = !_soundOn;
    notifyListeners();
    if (_soundOn) {
      await _play();
    } else {
      await _guard(() => audio.stop(AudioChannel.music));
    }
  }

  void openRoster() {
    _rosterOpen = true;
    notifyListeners();
  }

  void closeRoster() {
    _rosterOpen = false;
    notifyListeners();
  }

  void sendHeart() {
    _hearts++;
    _heartTaps++;
    _reaction = TogetherReaction.hearts;
    notifyListeners();
  }

  void toggleNod() {
    _nodding = !_nodding;
    _reaction = TogetherReaction.nods;
    notifyListeners();
  }

  void clearReaction() {
    if (_reaction == TogetherReaction.none) return;
    _reaction = TogetherReaction.none;
    notifyListeners();
  }

  Future<void> _play() =>
      _guard(() => audio.play(AudioChannel.music, _source.track.asset));

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // 소리 실패가 방 화면을 막지 않는다. 오디오 상태는 컨트롤러가 가진다.
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
