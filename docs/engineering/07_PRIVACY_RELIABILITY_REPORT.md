# 07 — 개인정보 저장 안정성 및 팀 통합 의존성

검증일: 2026-12-07. **판정: 로컬 개인정보 저장의 확인된 경합은 수정·반복 검증됨. #37 및 #46의 제품 통합은 팀 리뷰 전까지 보류.** 기존 [06 보고서](06_RELEASE_READINESS_REPORT.md)와 검수 ZIP의 원본 로그를 확인했다. 운영 Supabase·실제 개인정보·팀원 브랜치·승인 에셋은 변경하지 않았다. 코드·테스트 커밋: `c0c889ef1b53c88ef7e344322973a7db6fd77209`.

## 재현과 원인

`supabase_private_data_local_test.dart`의 중복 저장 검사에서 수정 전 10회 중 **9 PASS / 1 FAIL**을 재현했다. 실패 시 `consentBefore=false`, `realtimeBefore=true`, `cachedConsent=true`였다. 합성 상태 진단에서 같은 Repository가 설정 변경의 오래된 `save_conversations=false` Realtime 이벤트 두 건을 동의 승인 뒤 수신했고, 현재 서버 값이 `true`인 이벤트가 뒤따랐다. 기존 코드는 이전 `false` 이벤트에 즉시 fail closed했으나 서버의 **현재 동의 상태를 재확인하기 전** 다음 저장을 거부했다. 진단 중에는 동의 승인 요청 자체가 이전 이벤트와 경합하여 실패한 경우도 확인했다. 별도 지연 HTTP 클라이언트의 `channelError`는 다른 Repository 인스턴스에서 발생했으며 이 실패의 직접 원인으로 판정하지 않았다.

## 최소 수정과 보안 보존

`SupabasePrivateDataRepository`는 오래된 Realtime 이벤트가 의심되는 경우에도 즉시 저장을 막고 서버 설정을 재조회한다. 재조회 응답은 같은 사용자·요청 세대·구독 상태에 속할 때만 적용한다. 정상 저장은 Realtime 구독 연결과 현재 서버 동의를 **원문 RPC 전에** 확인하며, 그 사이 동의 철회가 도착하면 `_saveEpoch`로 중단한다. 사용자가 이 기기에서 직접 철회를 요청한 동안에는 서버 조회가 오래된 `true`를 반환해도 로컬 차단을 유지한다. 서버 RPC의 동의 행 잠금 및 재검증은 변경하지 않았다. 원문·토큰·키를 진단 로그에 추가하지 않았다.

테스트에는 동의 전후·Realtime 연결 여부·동의 이벤트의 **boolean 상태만** 실패 설명에 남겼다. 두 세션 Realtime 테스트는 연결 끊김 시 원문 저장 실패, 재연결 후 서버 동의 재확인, 같은 요청의 정상 재시도 및 실제 행 수를 검증한다. 고정 `request_id`가 반복 테스트 간 전역 UNIQUE와 충돌하던 fixture도 실행별 합성 UUID로 수정했다. 실패를 무시하거나 sleep을 늘리지 않았다.

| 검증 | 실제 결과 |
| --- | --- |
| 수정 전 개인 데이터 테스트 | 10회 중 9 PASS / 1 FAIL; 추가 진단 실행에서도 실패 재현 |
| 수정 후 동일 테스트 독립 실행 | **20 PASS / 0 FAIL** (`/private/tmp/pogeunmungo_07_post/run_1.log` ~ `run_20.log`) |
| 두 세션 철회·연결 끊김·복구 | 최종 fixture로 **5 PASS / 0 FAIL**; 고정 ID fixture로 수행한 앞선 실행은 UNIQUE 충돌로 실패, 로그 보존 |
| 로컬 Auth 통합 | 1 PASS, 제품 로컬 스택 55321 |
| 실제 Auth/Data API | **71/71 PASS**, 격리 QA 스택 55921의 합성 사용자 JWT로 검증 |
| `dart format`, `flutter analyze --no-pub` | PASS, analyze 이슈 0 |
| 전체 `flutter test --no-pub` | **805 PASS / 0 FAIL / 3 SKIP**; 환경 변수가 없는 기본 실행의 기존 로컬 통합 3개 |
| iOS Simulator Debug Build | PASS |
| 실제 제품 앱의 인증 사용자 E2E | iPhone 14 Pro Simulator **1 PASS**; 합성 계정 A 가입→동의→대화 저장→기록 조회→로그아웃→재로그인·기록 복구→로그아웃→계정 B 가입·빈 기록 확인 |
| 실제 iPhone | NOT_RUN, 연결 실기기 없음 |

20회 통과가 모든 Realtime 장애를 제거했다는 뜻은 아니다. 연결이 실제로 끊긴 동안 원문은 보내지 않았고, 재연결 후 서버 동의를 다시 확인할 수 있을 때만 재시도를 성공 처리했다. 이미 전송된 요청을 회수할 수 있다고 주장하지 않는다. 운영 개인정보 저장은 OFF다.

실제 앱 E2E는 `integration_test/authenticated_privacy_journey_test.dart`에서 `lib/main.dart`를 실행하고, 로컬 publishable key·합성 계정만 사용했다. 최초 시도들은 가입 완료 대기, 미완료 대화 상태, 화면 전환 중 탭이라는 **테스트 조작 문제**로 실패했으며 최종 경로에서 해결했다. Keychain 플러그인을 사용하는 시뮬레이터 결과이지 실기기 검증은 아니다. 네트워크 중단 중 실제 앱 UI의 오류·복구, 앱 강제 종료 후 세션 복원, 잔여 JWT 차단, 운영 환경 저장은 이 E2E 범위 밖이다.

## pgTAP fixture와 최신 PR

06 단계의 87/88 실패는 QA DB의 검수 도서 시드 **15권**과 기존 테스트가 추가한 공개 fixture **2권**을 합산한 17권을, 테스트가 전역 기대값 2로 비교한 데서 발생했다. 최신 #45는 fixture만 필터링하고 공개 상태도 별도 확인하도록 수정했다. 팀원 원본 파일을 변경하지 않고, 최신 #45 SQL을 `/private/tmp`에 읽기 전용 복사해 같은 **시드가 있는** 격리 QA DB에서 실행한 결과 해당 파일 **26/26 PASS**, 5개 pgTAP 파일 합계 **89/89 PASS**였다. 시드를 제거한 별도 초기 DB 실행은 NOT_RUN이며, 최신 수정은 아직 develop에 병합되지 않았다.

`git fetch origin --prune`와 GitHub PR 조회 결과: `origin/develop`은 `39af8e8`; #37은 OPEN/MERGEABLE `4fbf6ac`, #42는 Draft `effc42b`, #43은 OPEN `4f67436`, #44는 OPEN `e1d5433`, #45는 OPEN/MERGEABLE `b82c23e`, #46은 OPEN/MERGEABLE `7f3c2f7`이다. #46의 base는 #45 브랜치이며 merge base가 `b82c23e`로 일치한다. #37은 아직 미병합이므로 **SupabaseRecommendationHistoryRepository는 BLOCKED**이고 중복 스키마·RPC를 만들지 않았다.

## #46 나만의 방 및 함께 듣는 방 정렬

팀 인계 문서 `docs/engineering/TEAM_ALIGNMENT_MY_ROOM_TOGETHER.md`는 #46 브랜치에서 확인했다. `git merge-tree --write-tree`로 기존 Domain A 로컬 후보와 최신 #46을 결합했을 때 텍스트 충돌은 `lib/app/guest_journey_page.dart` 한 곳이다. #45는 열람 책상 `AppRoutes.rest` placeholder를 실제 `RestPage`에 연결했지만 #46은 서점·추천·열람 책상 진입을 `MyRoomPage`로 바꾸며 **기존 15/30/60분 `RestTimer`의 UI·종료 처리 경로를 사용하지 않는다.** 코드는 남아 있어도 제품 기능으로 도달할 수 없다. 타이머를 삭제하거나 완료로 판정하지 않았다.

**권장 계약:** #46의 `MyRoomPage`와 `lp_catalog.dart`를 시각·음원 기준으로 유지하면서, 모든 `AppRoutes.rest` 진입 경로가 공유 `AudioController`와 경로별 단일 `RestTimer`를 받게 한다. 타이머 시작·일시정지·재개·취소·종료 시 기존 `audio.setEndsAt` 계약을 유지하고, 종료 시 음악·자연음을 멈추고 `setEndsAt(null)`을 호출한다. 화면 이탈 시 타이머를 해제한 뒤 `stopRest()`와 장면 복귀 순서를 보장한다. `RestPage`를 별도 제품 화면으로 다시 노출하지 않는다. **MyRoomPage와 공통 라우트는 팀원 소유이므로 이 변경은 팀 리뷰 후 적용**한다.

`InteractionId.togetherRoom`, `AppRoutes.togetherRoom`, `TogetherRoomSource` 및 `LocalTogetherRoomSource`의 추가는 기존 ID를 바꾸지 않는다. 실제 서버 동기화는 없다. 다만 `TogetherPage`는 현재 가짜 참여 인원을 **“명이 함께 듣는 중”**으로 표시한다. P2 로컬 시연에 한정해야 하며, 실제 참여자로 오인시키는 현재 문구의 제품 노출은 차단한다. 신규 방 배경·방문객 에셋의 승인·권리도 팀원 확인 전이다. BGM·LP·SFX·오디오 엔진은 수정하지 않았다.

현재 로컬 후보 `feature/domain-a-privacy-reliability`는 기존 `integration/domain-a-design-readiness`의 08dce0d 위에 개인정보 수정만 얹은 상태다. #45/#46 코드는 아직 이 후보에 합치지 않았다. 이력 중복은 `merge-base`와 `--cherry-pick`으로 확인했고, #46은 최신 #45 HEAD를 직접 부모로 둔다. #46을 그대로 결합하면 텍스트 충돌 외에 타이머·기존 게스트 E2E의 `RestPage` 기대값이 의미적으로 깨진다. 팀 합의 전 통합 완료로 표시하지 않는다.

## 남은 작업과 검증 로그

- #37이 develop에 들어온 뒤 서버 추천 이력 Repository와 A/B RLS·멱등성·단회 응답·세션 전환을 구현한다.
- #45/#46 통합 리뷰에서 타이머 유실, 열람 책상·추천·서점의 방 진입, 장면별 오디오 복귀 및 P2 가짜 참여자 표시를 해결한다. 원격 PR 병합은 수행하지 않았다.
- 실제 iPhone에서 Keychain 복원·계정 전환·잔여 JWT·오디오 청취를 검증한다. 운영 저장 활성화와 삭제 정책은 사용자 결정을 기다린다.

주요 로컬 로그: `/private/tmp/pogeunmungo_07_post/`, `pogeunmungo_07_reconnect_repeat_*.log`, `pogeunmungo_07_pgtap_latest.log`, `pogeunmungo_07_api_test.log`, `pogeunmungo_07_final_analyze.log`, `pogeunmungo_07_flutter_test.log`, `pogeunmungo_07_ios_build.log`, `pogeunmungo_07_authenticated_e2e_final.log`, `pogeunmungo_07_merge_tree.txt`. 합성 `phase07-*`/`domaina07-*` 계정 20개는 격리 QA DB에서 삭제 확인 후 그 QA 스택만 백업을 유지한 채 중지했다. 실제 키·토큰·원문은 보고서에 포함하지 않는다.
