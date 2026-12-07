# 11. 최종 백엔드 연결 및 단일 통합 PR

검증일: 2026-12-08 · 작업 브랜치: `integration/domain-a-phase10-candidate` · 기준 `origin/develop`: `cb9261548d703a0fdf48404625dc8fccb1eb82a2`

## 판정

**로컬 통합 제품 검증 완료, 원격 병합 대기.** #48의 추천 기록 Repository 변경을 #47 통합 후보에 동일한 patch로 포함하고 실제 앱 경로에 연결했다. 운영 개인정보 저장은 계속 비활성이다. #47에는 아직 대영의 GitHub 리뷰가 없으므로 병합하지 않았다. #46도 유지한다.

## 최신 PR과 변경 보존

| PR | 확인 상태 | 조치 |
| --- | --- | --- |
| [#37](https://github.com/Minimin0/Pogeunmungo/pull/37) | MERGED | 기존 추천 기록 DB·RLS·RPC 계약 사용. 새 migration 없음. |
| [#42](https://github.com/Minimin0/Pogeunmungo/pull/42) | CLOSED | #47에 포함된 변경을 중복 적용하지 않음. |
| [#45](https://github.com/Minimin0/Pogeunmungo/pull/45) | MERGED | develop 기준 유지. |
| [#46](https://github.com/Minimin0/Pogeunmungo/pull/46) | OPEN / CONFLICTING, `9ce801e43e777d36f505307b00dba57c64a7ab90` | #47 ancestry에 해당 HEAD 포함. 팀원 소유 `assets/`, 공간·오디오·함께 듣는 방, 음원 생성 도구의 #46→통합 후보 diff 없음. 종료하지 않음. |
| [#47](https://github.com/Minimin0/Pogeunmungo/pull/47) | Draft / MERGEABLE, 리뷰 없음 | 단일 통합 후보. 이 보고서 작성 전 원격 HEAD `6034431390876233ca57f0b8505d7f7ec4afcfa5`; 최신 로컬 구현 `4a314f524a654aefa1af89cd2086b4c59e030bec`. |
| [#48](https://github.com/Minimin0/Pogeunmungo/pull/48) | Draft / MERGEABLE | `c414764e434abee359febf611232d39291f21b29`의 patch-id와 통합 후보 cherry-pick `238c9a2`의 patch-id가 일치. 단일 PR 반영 후 중복 처리 가능. |

최신 #46의 MyRoomPage, TogetherPage, 24명 군중 배치, 가상 참여자 안내, LP·자연음·BGM·SFX, 새소리 음량 보정 및 공유 `AudioController`를 유지했다. Domain A의 `RestTimer` 15·30·60분 선택, 종료 시 오디오 정지와 `setEndsAt(null)`, 개인정보 fail-closed 및 Realtime 준비 확인도 유지했다. 디자인·에셋 원본과 팀원 소유 코드는 수정하지 않았다. #46 충돌은 PR 기준 브랜치 및 중복 변경의 문제이며 #47에서 팀원 변경이 빠졌다는 근거는 발견하지 못했다.

## 실제 제품 연결

변경 파일: `lib/app/app_services.dart`, `lib/app/guest_journey_page.dart`, `lib/features/recommendation/data/{memory_recommendation_history,supabase_recommendation_history_repository}.dart`, `lib/features/recommendation/presentation/recommendation_page.dart`, `lib/features/settings/presentation/settings_page.dart`, `test/features/recommendation/supabase_recommendation_history_local_test.dart`, `integration_test/recommendation_history_product_test.dart`.

- 기존 메모리 구현과 #48 서버 구현이 같은 `RecommendationHistory` 계약을 사용한다. 게스트는 메모리, 로그인 사용자는 **명시적으로 구성된 로컬 Supabase**에서만 서버 Repository를 사용한다. 세션 만료 시 호출을 거부하고 사용자 전환 뒤 늦은 응답을 적용하지 않는다.
- `bootstrap.dart`의 기존 게이트는 loopback URL (`127.0.0.1`/`localhost`)에서만 `localClient`를 `AppServices.local`에 전달한다. 운영 URL은 메모리 구현을 사용하며 로그인만으로 운영 저장을 켜지 않는다. Flutter에는 publishable key만 전달했다.
- 실제 앱 E2E에서 A의 추천 거절→재추천→수락→기록 조회→로그아웃·재로그인 복원, B의 빈 기록을 확인했다. 기존 #48 테스트와 직접 API에서 동일 `request_id` 재시도, 단회 응답, 도서 ID·버전, RLS·활성 세션을 확인했다. 오프라인 실패 후 정상 복구와 게스트 메모리 fallback도 로컬 테스트로 검증했다.
- 추천 이력은 대화 저장 동의와 별개 데이터다. 추천 이력의 운영 저장 범위·동의·삭제 정책은 아직 팀 승인 대기이며, 이번 구현으로 확정하지 않았다. 서버에는 감정 원문, 대화 원문, 추천 이유 원문을 추가하지 않았다.

## 최신 통합 HEAD 검증

| 검증 | 실제 결과 |
| --- | --- |
| `dart format --output=none --set-exit-if-changed` | PASS, 변경 Dart 8개 파일 |
| `flutter analyze` | PASS, 0 issue |
| `flutter test` | **826 PASS / 0 FAIL / 4 SKIP**. 추가 Skip는 환경 변수 없는 로컬 Supabase 테스트; 별도 실제 환경 실행 PASS. 이전 #47의 826/3과 합산하지 않음. |
| 실제 로컬 Flutter Repository 테스트 | 3 PASS: 저장 동의 Realtime, 개인 기록, 추천 기록 |
| 실제 제품 진입점 iOS Simulator E2E | 게스트 1 PASS, 인증·대화 기록 1 PASS, 추천 기록 A/B 1 PASS |
| `flutter build ios --simulator --debug` | PASS. 로컬 URL과 publishable key를 넣은 발표용 Debug 빌드 설치 및 시뮬레이터 실행 PASS. 배포용 서명·Archive는 NOT_RUN. |
| 로컬 pgTAP | 최초 **87/89 FAIL 2**: 이전 합성 E2E 추천 기록이 남아 전체 행 수 전제가 깨짐 (`have 10/9`, `want 1/0`). `phase10`/`phase11` 합성 계정만 cascade 정리 후 **89/89 PASS**. 팀원 소유 테스트·기대값은 수정하지 않음. |
| 실제 Auth/Data API | 71/71 PASS |
| 실제 추천 기록 API | 17/17 PASS |
| DB lint | PASS, public/private schema 오류 없음 |
| `git diff --check`·변경 범위·비밀정보 | PASS. migration·패키지·원본 에셋·팀원 코드 변경 없음. |
| iPhone 실기기 | NOT_RUN: 연결된 실기기 없음. Keychain, AVAudioSession, 실제 청취·성능 미검증. |

로그(로컬 임시 파일): `/private/tmp/pogeunmungo_11_flutter.log`, `_11_local_integration_final.log`, `_11_pgtap.log`(초기 실패), `_11_pgtap_final.log`, `_11_auth_data_api.log`, `_11_recommendation_api.log`, `_11_guest_e2e_final.log`, `_11_auth_e2e_final.log`, `_11_history_e2e_final.log`, `_11_demo_build.log`, `_11_demo_launch.log`. 로그에 로컬 개발 키 실제 값은 기록하지 않았다.

## 병합 및 발표 준비

#47을 단일 검토 PR로 사용하되, **대영의 최신 UI·공간·오디오 구현 우선**과 Domain A 보안·타이머 보존을 리뷰에서 확인해야 한다. #47 리뷰·팀 합의와 사용자 병합 조건이 충족되기 전에는 병합하지 않는다. #46은 #47 병합 및 변경 보존 확인 후 팀원과 중복 PR 처리한다. #48의 별도 Draft PR은 동일 patch가 #47에 포함되므로 중복 병합 대상에서 제외한다.

발표용 시뮬레이터 Debug 앱은 `build/ios/iphonesimulator/Runner.app`에 생성하여 설치·실행했다. 인증/추천 기록 시연에는 프로젝트 전용 로컬 Supabase QA 스택과 합성 계정이 필요하다. 운영 Supabase에는 migration 또는 개인정보 데이터를 적용하지 않았다.

운영 활성화 전 사용자·팀 결정: 채팅과 추천 이력 저장 범위 및 동의·철회, 개별/전체 삭제와 계정 삭제, 로그·캐시·백업 보존, 세션 폐기, 실제 운영 RLS·GRANT 재검증. 대영 담당: 신규 이미지·음원 사용 권리, 실제 청취·실기기 오디오, 디자인 최종 승인. 실제 iPhone에서 Keychain 복원·갱신·로그아웃·계정 전환 및 잔여 JWT 접근도 검증해야 한다.

**최종 권고:** 로컬 통합 제품은 리뷰 가능한 상태다. #47 원격 병합과 출시/운영 저장은 아직 차단된다.
