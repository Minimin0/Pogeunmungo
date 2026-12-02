import '../domain/audio_controller.dart';

/// 게스트 슬라이스에 권리 확인된 음원이 없을 때 쓰는 무음 포트.
class SilentAudioPort implements AudioPort {
  const SilentAudioPort();

  @override
  bool get playing => false;

  @override
  Stream<Object> get errors => const Stream.empty();

  @override
  Future<void> load(String sourceId, {required bool loop}) async {
    throw StateError('승인된 음원이 없습니다');
  }

  @override
  Future<void> play() async {
    throw StateError('승인된 음원이 없습니다');
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> dispose() async {}
}
