# 휴식 공간 오디오 연결 안내 (최민용)

휴식 화면은 최민이 만든다. 노대영(도메인 B)은 오디오 인터페이스만 제공한다.

## 현재 연결 상태

- `AudioController`: 채널(`music`, `nature`, `effects`, `voice`)별 재생·일시정지·정지·
  음량·음소거·페이드. 기존 API는 바뀌지 않았다.
- `SceneAudio` (`lib/features/audio/domain/scene_audio.dart`): 장면별 BGM,
  크로스페이드, 앱 백그라운드 진입 시 일시정지와 복귀 시 재개. 마지막 요청만 반영하는
  큐라 빠르게 전환해도 겹치거나 새지 않는다.
- 앱 생명주기 연결은 `PogeunmungoApp` 상태에서 `attach()`/`detach()`로 한다.

## 휴식 화면이 지켜야 할 규칙

1. 휴식 화면은 `SceneAudio`를 쓰지 않고 **`AudioController`를 직접** 다룬다.
   가게 쪽은 `_openRest`에서 `sceneAudio.leave()`로 서점 BGM을 끈 뒤 화면을 연다.
2. 화면이 닫힐 때(`dispose`) 음악과 자연음을 멈춘다(현재 `RestPage`가 `stopRest()`로 처리).
   가게 쪽은 화면이 **완전히 사라진 뒤** 서점 BGM을 다시 튼다. 그 전에 틀면 `dispose`가
   바로 꺼 버리기 때문이다(`guest_scene_wiring_test`로 검증).
3. 앱 백그라운드 전환 중 일시정지는 `RestPage`의 `didChangeAppLifecycleState`가 맡는다.
4. 음원 id는 아래 기본 트랙을 쓴다. 최종곡으로 바꿀 때는 같은 파일명으로 교체한다.

## 기본 트랙

```text
assets/audio/music/rest_music.wav   (음악 채널)
assets/audio/music/rest_nature.wav  (자연음 채널)
assets/audio/sfx/lp_start.wav       (LP 시작 효과음, SfxId.lpStart)
```

상수는 `SceneAudio.defaultTracks[AudioScene.rest]`에서 읽는다.

## 효과음 ID (`SfxId`)

`footstep`, `pageTurn`, `cardAppear`, `shelveBook`, `doorBell`, `doorClose`, `lpStart`
(앞 두 개와 `shelveBook`이 이번에 추가됐다). 화면은 `SfxScope.of(context).play(...)`만 쓴다.

## 아직 검증하지 못한 것

실기기에서의 백그라운드 오디오와 AVAudioSession 동작은 확인하지 못했다.
음원은 임시 합성음이라 실제 청감은 미확인이다.
