# Phase 2-A4 휴식·오디오 중간 보고

**판정:** 합성 소스 기반 독립 로직과 기본 화면 검증 완료. A4 전체 완료 및 제품 음원 적용은 대기. 기준 `develop`/`6b86923`; 작업 `feature/rest-audio`. [도메인 계약](DOMAIN_CONTRACTS.md)과 [보안·출시 경계](SECURITY_CONTRACT.md)를 따른다.

## 구현

- `lib/features/audio/domain/audio_controller.dart`: 음악·자연음·효과음·발화음 채널, 상태/오류 코드, 중복 효과음 억제, 채널별 직렬 실행, 음소거, 볼륨, fade, 일시정지·재개·정지, 인터럽트 시작 시 일시정지, 자원 해제. 새 볼륨 조작은 진행 중인 fade를 취소한다. 효과음과 발화음은 같은 `sfxVolume` 설정을 공유한다. 인터럽트 종료 시 자동 재개하지 않는 것은 임시 안전 동작이며 팀 정책 결정이 필요하다.
- `lib/features/audio/data/just_audio_port.dart`: 설치된 `just_audio` 사용. 재생 Future 및 playback event의 나중 오류를 컨트롤러로 전달한다. 제품 음원 경로는 포함하지 않았다.
- `lib/features/rest/domain/rest_timer.dart`: UTC 절대 종료 시각과 재개 시 `check()`; 완료 콜백으로 음악·자연음 중단. `RestPage`는 주입된 검수 음원 ID만 재생하며 소스가 없으면 재생 버튼을 비활성화한다. 화면에서 재생·일시정지·정지, 타이머 시작·취소와 채널별 오류를 표시한다.
- 호스트 구성 예: `RestTimer(onFinished: () async { await audio.stopRest(); audio.setEndsAt(null); })`; 앱 lifecycle 복귀 시 `timer.check()` 호출. 이 연결은 기본 앱에 아직 없다.

## 검증

| 검사 | 결과 | 한계 |
| --- | --- | --- |
| `dart format` | PASS | 변경 Dart 파일 |
| `flutter analyze` | PASS | 0 issue |
| `flutter test` | PASS | 33 pass: Foundation 25 + A4 신규 8 |
| 오디오·타이머·화면 | PASS | 독립 채널, 공유 볼륨·음소거, fade 경합, 로드/후행 오류, 인터럽트 일시정지, dispose, 절대 종료, 소스 없음 |
| `flutter build ios --simulator` | PASS | Runner.app 생성 |
| 실제 iPhone 청취·인터럽트·AVAudioSession | NOT RUN | 제품 음원·실기기·정책 필요 |
| 실제 SfxPlayer·기본 앱 경로 | NOT RUN | 공통 계약 PR 병합 필요 |

## 남은 A4 작업과 결정

중앙 오디오와 공통 `SfxPlayer` 연결, `audio_session` 구성·인터럽트 종료 정책, 앱 비활성화/재개 호출, 실제 음원 권리·청취, 실기기 중복 재생과 자원 해제 검증이 필요하다. 백그라운드 오디오 및 잠금 화면 제어는 P1로 유지한다. 제품 DB 환경설정 저장은 A6의 승인된 정책·마이그레이션 이후 연결한다. 검증용 POC WAV를 제품 화면이나 배포용 소스로 사용하지 않는다.
