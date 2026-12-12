# 최종 제출용 검증 기록

제품 소스 기준: develop 2e61154, main 제품 통합 56d0a5a ([PR #53](https://github.com/Minimin0/Pogeunmungo/pull/53)). 최종 개발 검증 근거는 [PR #52](https://github.com/Minimin0/Pogeunmungo/pull/52)입니다. 이 문서는 기존 기록을 정리한 것이며 새로운 테스트 실행을 의미하지 않습니다.

## 1. 결과와 범위

| 검증 | 기록 | 범위 |
| --- | --- | --- |
| Dart format, Flutter analyze, diff check | PASS | #52 최종 후보 |
| Flutter test | 849 PASS / 0 FAIL / 4 SKIP | #52 최종 후보 |
| iOS Simulator Debug Build | PASS | #52 최종 후보 |
| 일반·빠른 추천 E2E | 2 PASS | iPhone 14 Pro 시뮬레이터, #52 최종 후보 |
| 인증 추천 기록 A/B 격리 | 1 PASS | 이전 제품 커밋, 최종 UI 변경 후 재실행 안 함 |
| 동의·대화 기록·로그아웃 E2E | 1 PASS | 이전 제품 커밋, 최종 UI 변경 후 재실행 안 함 |
| 로컬 DB pgTAP | 89/89 PASS | 격리 QA DB, 최종 UI 전용 변경 전 |
| Auth/Data API | 71/71 PASS | 로컬 QA DB, 합성 계정 |
| 추천 기록 API | 17/17 PASS | 로컬 QA DB, 합성 계정 |
| 실제 iPhone, 운영 Supabase, 배포 Archive | NOT RUN | 검증 범위 밖 |

SKIP 4건은 로컬 Supabase 환경 변수에 의존하는 테스트입니다. 다른 시점의 테스트 수를 합산하지 않습니다. 최종 머지 커밋에서 직접 새 실행한 로그가 아니라 PR에 남은 결과입니다.

## 2. 결함 발견 및 해결 사례

- DB fixture 격리: 기존 데이터가 있는 QA DB에서 전체 행 수 전제 때문에 85/88 PASS, 3 FAIL을 재현했습니다. fixture 범위를 제한하여 89/89 PASS로 개선했고 합성 이력 추가 후에도 같은 결과를 기록했습니다. 제품 DB 계약과 RLS 기준은 유지했습니다. [#52](https://github.com/Minimin0/Pogeunmungo/pull/52)
- 몽글 눈 깜빡임: 전체 프레임 페이드 때문에 몸통까지 반투명해지는 문제를 승인 프레임 전환으로 개선했습니다. [#51](https://github.com/Minimin0/Pogeunmungo/pull/51)
- 로그인 E2E: 이전 검증에서 잘못된 키 형식으로 2회 실패했고 publishable key로 재실행하여 통과했습니다. 실패 기록을 유지했습니다. [통합 보고서](engineering/10_ACTUAL_PR_INTEGRATION_REPORT.md)
- 오디오: 타이머 10초 페이드아웃, 백그라운드 오디오 코드 및 시간대 연출은 [#50](https://github.com/Minimin0/Pogeunmungo/pull/50)에 포함되었습니다. 실제 기기 동작 및 청감은 미검증입니다.

## 3. 테스트 코드 바로가기

| 영역 | 테스트 |
| --- | --- |
| 이동·충돌·좌표 | [SpaceMovement](../test/features/space/space_movement_test.dart), [WorldViewport](../test/features/space/world_viewport_test.dart) |
| 대화와 추천 | [DialogueMachine](../test/features/librarian/dialogue_machine_test.dart), [RecommendationEngine](../test/features/recommendation/recommendation_engine_test.dart) |
| 화면·접근성 | [추천 접근성](../test/features/recommendation/recommendation_accessibility_test.dart), [카메라](../test/features/space/space_view_camera_test.dart) |
| 오디오·타이머 | [AudioController](../test/features/audio/audio_controller_test.dart), [RestTimer](../test/features/rest/rest_timer_test.dart) |
| 제품 여정 | [게스트](../integration_test/guest_product_journey_test.dart), [인증·개인정보](../integration_test/authenticated_privacy_journey_test.dart), [추천 기록](../integration_test/recommendation_history_product_test.dart) |
| 데이터베이스 | [pgTAP](../supabase/tests/) |

## 4. 재현 명령

```bash
flutter pub get
flutter analyze
flutter test
flutter build ios --simulator --debug
flutter test integration_test/guest_product_journey_test.dart -d <simulator-device-id>
```

iOS 빌드와 통합 테스트는 macOS/Xcode 및 실행 가능한 시뮬레이터가 필요합니다. 서버 검증은 별도 로컬 환경에 한정합니다. [실행 가이드](SUBMISSION_RUN_GUIDE.md)

## 5. 남은 검증

실기기 Keychain 및 세션 전환, 백그라운드/잠금 오디오, 실제 청취와 장시간 성능, 운영 데이터 정책·DB 검증, 사용 권리 증빙, 배포용 서명은 별도입니다. 최종 UI 캡처 및 시연 영상은 기존 PR에서 로컬 경로로 보고되었으며 본 저장소의 이전 단계 캡처와 구분합니다.
