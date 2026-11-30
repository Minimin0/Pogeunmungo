# Phase 1-C3 — Audio System & Librarian Interaction POC

## 1. 최종 판정

**Conditional Go — Phase 1-D 데이터·인터페이스 계약 논의 착수 가능.** 검증용 음원 4개와 별도 Flutter 진입점에서 음악·합성 자연음·페이지 효과음·사서 발화음을 독립 플레이어로 연결했다. 시뮬레이터에서 두 장시간 채널의 동시 `playing` 상태, 음소거·복구, 일시정지·재개, 페이드, Home 전환 시 일시정지, 휴식 타이머 종료와 대화 안전 안내 전환을 확인했다. 오디오의 **실제 청취 품질, 실기기 백그라운드·잠금 화면 재생, 이어폰·전화 인터럽트**는 아직 검증되지 않았다. 제품용 오디오 계약과 아트·음원은 확정하지 않는다.

## 2. 체크포인트 커밋 SHA

**`8cb29da7c269cf2a37bbb5bb6e067e4ee860676d`** — `feat: validate local Supabase authentication and RLS`. 브랜치 `feature/foundation`, 이전 체크포인트 `27878da2ba6cc7bdec5acce5c5d33446a62c4f8f`. Phase 1-C2의 신규 12개 파일을 명시적으로 스테이징해 `git diff --cached --check`를 통과한 뒤 지정된 로컬 커밋만 만들었다. 사전 검증: Dart format, `flutter analyze`, 기존 Flutter 14개, pgTAP 18개, 실제 로컬 Auth/Data API 33개 assertion 모두 PASS. 출처 불명 파일·민감 키·추적된 빌드 산출물은 없었다. Push·merge·추가 커밋 없음.

## 3. 오디오 시스템 구조

`lib/poc/audio/audio_coordinator.dart`의 POC 전용 `AudioCoordinator`는 `music`, `nature`, `effects`, `voice` 네 채널을 관리한다. 각 채널은 별도 `AudioPort`를 갖고 `JustAudioPort`가 `just_audio.AudioPlayer`에 연결한다. 음악·자연음은 반복 재생하고 페이지·발화음은 짧은 비반복 효과음이다. 채널별 0–1 볼륨, 전체 음소거, 음소거 해제 시 이전 볼륨 복원, 장시간 채널의 일시정지·재개, 효과음 중복 억제, 페이드의 최신 명령 우선, 자원 해제를 검증했다. 채널별 비동기 명령을 직렬화하되 서로 다른 플레이어는 병렬로 시작한다. 화면의 10초 휴식 타이머는 두 장시간 채널을 페이드아웃하고 일시정지한다. 타이머의 절대 종료 시각 보존 및 백그라운드 서비스 연동은 제품용 작업으로 남긴다.

`lib/poc/audio_dialogue/main.dart`만 이 POC를 실행한다. 제품 `lib/main.dart`의 게스트 진입 및 기존 공간·추천·백엔드 POC는 연결하거나 수정하지 않았다. 검증용 UI는 단순 텍스트·버튼·도형이며 최종 시안이 아니다.

## 4. 패키지 선택 근거 및 버전

| 후보 | 결과 | 근거 |
| --- | --- | --- |
| `just_audio` **0.10.6** | 도입, 정확한 버전 고정 | iOS 지원, 여러 플레이어·asset·반복·볼륨·seek·dispose API. Dart 최소 3.6, Apache-2.0/MIT. [패키지](https://pub.dev/packages/just_audio/versions), [문서](https://pub.dev/packages/just_audio) |
| `audio_session` **0.2.4** | 도입, 정확한 버전 고정 | iOS `AVAudioSession` 설정과 인터럽트·출력 변경 스트림. Dart 최소 3.6, MIT. [패키지](https://pub.dev/packages/audio_session/versions), [문서](https://pub.dev/packages/audio_session) |
| `audio_service` 0.18.19 | 이번 POC에서 설치하지 않음 | 잠금 화면 제어와 장시간 백그라운드 서비스는 P1 범위. 이번 테스트에는 필요하지 않으며 설정·전이 의존성이 늘어난다. [패키지](https://pub.dev/packages/audio_service) |

Flutter 3.47.2/Dart 3.13.2 및 iOS 26.5 시뮬레이터에서 의존성 해결·빌드·실행을 확인했다. `pubspec.lock`은 추적된다. 두 직접 패키지 도입으로 전이 의존성 10개를 포함한 총 12개 패키지가 추가됐다. `supabase_flutter` 2.18.3과 SDK는 유지했다. 공식 저장소의 보안 공지 페이지를 검토했으나 페이지가 완전한 목록을 제공하지 않아 공개 취약점 부재나 전체 전이 의존성의 안전성을 확정할 수 없다.

## 5. AVAudioSession 정책

POC 시작 시 `AudioSessionConfiguration.music()`을 한 번 설정한다. `audio_session`의 iOS 앱 전체 세션 설정을 사용하고, 인터럽트 시작과 이어폰 등 출력 변경 이벤트에서는 네 채널을 일시정지한다. 앱이 `inactive`/`paused`가 되면 일시정지하며 복귀 시 자동 재개하지 않는다. 재개는 사용자의 명시적 버튼으로 수행한다. 시뮬레이터에서 Device Hub Home → 앱 재진입 후 **`App inactive; paused`** 표시를 확인했다.

`UIBackgroundModes=audio`를 추가하지 않았고 `audio_service`도 설치하지 않았다. 잠금 화면·백그라운드 재생은 P1 기술 검증이며 현재 제품의 기본 동작이라고 주장하지 않는다. iOS 세션이 다른 앱의 오디오와 실제로 어떻게 섞이거나 중단되는지는 실기기에서 확인해야 한다. [audio_session 인터럽트 안내](https://pub.dev/packages/audio_session).

## 6. 사서 대화 상태 머신

`DialogueMachine`은 `greeting → purposeSelection → emotionInput → clarification → recommendation → retry/completed` 및 `safetyGuidance` 전환을 명시한다. 허용되지 않은 선택과 완료 후 전환은 거부한다. 안전 안내와 종료는 텍스트 출력 중에도 즉시 일반 흐름을 중단한다. 위기 표현 **자동 탐지는 구현하지 않았다**. 안전 안내는 POC의 명시적 버튼으로만 진입한다.

`DialogueController`는 Dart 타이머로 문자를 점진적으로 표시하고 구두점에서 잠시 멈춘다. 빠른 일반 선택은 첫 입력에서 텍스트를 완성하고 발화음을 중단하며 다음 입력에서 상태를 전환한다. 애니메이션 감소 옵션은 텍스트를 즉시 보여준다. 화면 종료 시 타이머·효과음·플레이어를 해제한다. 실제 도서·대화 기록·외부 LLM·서버 전송은 사용하지 않는다.

## 7. 발화음 및 ASMR 동기화

발화음은 세 글자 단위로 짧은 합성 톤을 요청하고, 중복 재생 중에는 추가 요청을 무시한다. 대화 건너뛰기·상태 전환·화면 종료는 발화 채널 중단을 요청한다. 추천·재추천 단계에는 합성 페이지 효과음을 요청한다. 전체 음소거는 발화·페이지 효과에도 적용된다. 자막과 효과의 **지각적 동기화 및 음질**은 청취 검증이 필요하다.

`assets/poc/audio/`의 `music.wav`, `nature.wav`, `speech.wav`, `page.wav`는 `tool/generate_poc_audio.py`가 Python 표준 라이브러리로 직접 합성했다. 외부 음원·실제 사용자 데이터가 없으며 최종 에셋이 아니다. 출처·용도는 `docs/engineering/ASSETS.md`에 기록했다.

## 8. 테스트별 PASS / FAIL / NOT RUN

| 항목 | 결과 | 근거 |
| --- | --- | --- |
| Phase 1-C2 체크포인트 기준선 | PASS | Flutter 14, pgTAP 18, 실제 API 33 |
| `flutter pub get` | PASS | 정확한 두 패키지 버전, lockfile 생성 |
| Dart format / `flutter analyze` | PASS | 형식 차이 0, 분석 issue 0 |
| `flutter test` | PASS | 총 25개: 기존 14 + 신규 11 |
| 음악·자연음 별도 플레이어 동시 상태 | PASS | 단위 테스트 및 시뮬레이터 `Two layers playing` |
| 볼륨·음소거·복구·중복 억제 | PASS | 단위 테스트 및 시뮬레이터 컨트롤 상태 |
| 비동기 명령 경쟁·페이드·해제 | PASS | 최신 볼륨 우선·대기 중 dispose 테스트, 시뮬레이터 페이드 0% |
| 대화 전이·거부·빠른 탭·건너뛰기 | PASS | 상태 머신·컨트롤러 테스트 및 화면 전환 |
| 안전 안내·무음·애니메이션 감소 | PASS | 단위 테스트 및 시뮬레이터 표시 |
| Home 전환 시 일시정지·휴식 타이머 | PASS | Device Hub에서 `App inactive; paused`, `Rest timer ended; layers paused` |
| `flutter build ios --simulator` / POC 실행 / 기본 앱 실행 | PASS | Xcode 빌드·iPhone 17 Pro 화면 확인 |
| `git diff --check`, 신규 파일·비밀 정보 검사 | PASS | 최종 Git/텍스트 검사 |
| 실제 소리 출력·음량·음질·지각적 동기화 | NOT RUN | 자동화 상태·화면으로 청취를 대체하지 않음 |
| iPhone 실기기 잠금·이어폰·통화·다른 앱·백그라운드 오디오 | NOT RUN | 실기기 미연결, P1 설정 미적용 |

최종 결과에 FAIL은 없다. 중간 분석 경고는 불필요한 테스트 import 제거 후 재검증했다. 스크린샷 `PHASE_1C3_AUDIO_DIALOGUE_POC.png`은 시뮬레이터 POC 화면 증거다.

## 9. 전체 생성·변경 파일

| 경로 | 내용 |
| --- | --- |
| `pubspec.yaml`, `pubspec.lock` | 오디오 두 직접 패키지 정확한 버전 및 POC asset 등록 |
| `assets/poc/audio/{music,nature,speech,page}.wav` | 자체 합성 검증 음원 4개 |
| `tool/generate_poc_audio.py` | 결정적 음원 생성 및 WAV 자체 검사 |
| `lib/poc/audio/audio_coordinator.dart` | 4채널 상태·명령·페이드·해제 |
| `lib/poc/audio/just_audio_port.dart` | `just_audio` 어댑터 |
| `lib/poc/audio_dialogue/main.dart` | 독립 시뮬레이터 POC 진입점 |
| `lib/poc/librarian/dialogue_machine.dart`, `dialogue_controller.dart` | 상태 전이·타이핑·효과 연동 |
| `test/poc/audio_coordinator_test.dart`, `dialogue_poc_test.dart` | 신규 11개 테스트 |
| `docs/engineering/ASSETS.md` | 검증용 음원 출처·용도 |
| `docs/engineering/PHASE_1C3_AUDIO_DIALOGUE_POC.png` | 실행 화면 |
| `docs/engineering/PHASE_1C3_AUDIO_DIALOGUE_POC_REPORT.md` | 이 보고서 |

Phase 1-C2 체크포인트 이후에는 추가 Git commit을 만들지 않았다. 제품용 앱 경로, DB, 원격 Supabase, 실제 사용자 데이터는 변경하지 않았다.

## 10. 실기기 검증 필요 사항

실제 iPhone 연결 후 서명된 Debug 빌드에서 다음을 수동으로 기록한다. ① 음악·자연음·발화음·페이지 효과의 실제 동시 청취와 채널별 체감 볼륨, 음소거 해제, 반복 경계 잡음 ② 이어폰 연결/분리 때 출력 전환과 갑작스러운 스피커 재생 방지 ③ 화면 잠금·백그라운드 전환 때 의도한 중단/재개 ④ 전화·Siri·다른 음악 앱 인터럽트 후 사용자 제어 상태 ⑤ 휴식 타이머가 잠금·백그라운드에서 정확히 종료되는지. P1 백그라운드 재생을 채택하기로 결정한 경우에만 `audio_service`, `UIBackgroundModes=audio`, 잠금 화면 미디어 제어를 별도 검증한다. 시뮬레이터 Debug 결과로 실기기 음질·전력·성능을 확정하지 않는다.

## 11. 미해결 보안 사항 — Phase 1-D 필수 목록

1. iOS Keychain 기반 세션 저장과 현재 `shared_preferences` 세션 잔존 여부.
2. 로그아웃 후 발급된 access JWT의 만료 전 효력.
3. JWT 실제 만료, 계정 삭제, 잔여 세션·토큰 처리.
4. 저장 동의 철회 후 기존 대화 기록의 삭제·보존 정책.
5. 모든 개인 데이터 테이블에 대한 A/B 양방향 SELECT/INSERT/UPDATE/DELETE 권한 검증.
6. 대화 세션 `UPDATE`가 향후 원문 필드 추가 시 저장 동의를 우회할 수 있는지. 현재 POC 대화 테이블에는 원문 필드가 없어 이를 현재 원문 노출로 단정하지 않는다.
7. 로그·캐시·백업의 보존기간 및 삭제 보장.
8. `supabase_flutter`과 이번 오디오 패키지의 전이 의존성 보안 검토.

이번 단계에서는 백엔드 마이그레이션이나 RLS를 수정하지 않았다. 검증 범위에서 새 비밀 키 노출은 발견되지 않았다.

## 12. 제품 적용 권장안

오디오 채널 분리, 사용자 제어, 효과음 중복 억제, 상태 머신의 유효 전이 규칙은 제품 계약 후보로 재사용할 수 있다. POC의 `AudioCoordinator` 인터페이스, 합성 WAV, 임시 대사·도형, 10초 타이머, 세션 정책은 그대로 제품 사양으로 확정하지 않는다. P0 전면 재생에 필요한 최소 구조는 두 패키지로 충분해 보인다. P1 백그라운드·잠금 화면 연동은 실기기 검증과 팀 합의 후 `audio_service` 도입 여부를 결정한다.

`just_audio.play()`의 반환 Future는 재생 종료까지 유지되므로 POC 어댑터는 재생 시작을 기다리지 않는다. 시작 후 발생하는 비동기 플레이어 오류를 화면에 전달하는 경로는 이번 POC에 없으며, 제품 적용 전 오류 스트림 관찰과 사용자 오류 상태 처리가 필요하다.

## 13. Phase 1-D Go / No-Go

**Conditional Go.** 데이터 및 인터페이스 계약 작업은 시작할 수 있다. 제품의 오디오 기본 정책, 실기기 인터럽트·청취 품질, 세션 저장과 개인정보 삭제, 대화 저장 계약은 열린 결정으로 둔다. P1 백그라운드 재생을 P0 완료 조건으로 간주하지 않는다.
