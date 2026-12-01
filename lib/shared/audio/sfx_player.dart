import 'sfx_id.dart';

/// 화면과 기능이 효과음을 요청하는 최소 인터페이스.
///
/// 구현(최민)은 다음을 지켜야 한다.
/// - [play]는 **절대 던지지 않는다.** 재생 실패는 구현 내부에서 삼키거나 기록한다.
/// - 호출 측은 `footstep`처럼 자주 오는 소리를 제한하지 않고 이벤트마다 호출한다.
///   빈도 제한·중복 억제는 구현이 맡는다.
/// - 음소거·볼륨·`dispose` 이후 호출은 구현의 정책을 따르며 호출 측은 알 필요가 없다.
abstract interface class SfxPlayer {
  void play(SfxId id);
}

/// 아무 소리도 내지 않는 기본 구현. 테스트와 오디오 구현 연결 전에 쓴다.
class NoopSfxPlayer implements SfxPlayer {
  const NoopSfxPlayer();

  @override
  void play(SfxId id) {}
}
