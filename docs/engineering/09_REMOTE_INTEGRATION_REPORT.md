# 09 — 원격 통합 인계

작성일: 2026-12-07. 이 문서는 [08 최종 팀 통합 보고서](08_FINAL_TEAM_INTEGRATION_REPORT.md) 이후 확인된 변경과 검증만 기록한다.

## 판정과 원격 상태

**검토용 통합 후보 공유 완료, 병합 및 출시 보류.** 우리 소유 `integration/domain-a-phase08`의 제품 코드 HEAD `9e12bedfe27ab858660fac17378de7e717324f7f`를 push하고 develop 대상 [Draft PR #47](https://github.com/Minimin0/Pogeunmungo/pull/47)을 만들었다. 원격 병합, 운영 Supabase 변경, 실제 개인정보 저장 활성화는 하지 않았다. 보고서 커밋은 이 코드 HEAD 이후에 추가한다.

확인 당시 #37은 OPEN `4fbf6ac`, #42는 OPEN/Draft `effc42b`, #45는 OPEN `b82c23e`, #46은 OPEN `9ce801e`였다. #46의 직전 전달 HEAD `672126b`와 그 뒤 군중 5줄 배치·F05~F07/G01~G05 캡처 갱신까지 후보에 포함했다. 팀원의 새소리 WAV·생성 스크립트·TogetherPage는 최신 #46과 바이트·소스 diff가 없다. 기존 개인정보 수정 `c0c889e`와 MyRoomPage의 15·30·60분 RestTimer 연결도 보존했다. 팀원이 타이머 통합 방식을 수용했으며 구 RestPage를 별도 제품 화면으로 노출하지 않는다.

시연 안내는 팀원의 입장 시트, 상단 배지, 인원 시트가 기준이다. 기존 우리 측 중복 인원 문구만 제거했다. TogetherRoom은 가상 참여자를 사용하는 P2 로컬 시연이며 실제 참여자나 서버 동기화 기능이 아니다.

## Realtime 냉시작 결함

수정 전 로컬 QA 스택을 중지·재기동해 `Consent event did not arrive: initial approval`을 **2회 재현**했다. 소켓과 채널은 연결되어도 현재 동의 변경이 전달되지 않았다. replication 연결 신호만 기다린 중간 수정은 초기 승인을 통과했으나 철회 이벤트를 놓쳐 **1회 실패**했다. 원인은 `SUBSCRIBED` 및 replication 연결과 `postgres_changes` 확장의 실제 변경 스트림 준비 사이의 간격이다. [Supabase 문제 해결 문서](https://supabase.com/kb/troubleshooting/realtime-postgres-changes-troubleshooting)의 준비 신호와 설치된 SDK의 `onSystemEvents` 계약을 확인했다.

최종 수정은 `postgres_changes`의 `ok` 신호가 오기 전까지 동의를 확인된 상태로 취급하지 않고, 신호가 오면 서버의 현재 동의 값을 다시 조회한다. 오류·연결 해제·철회 시 fail-closed를 유지한다. 원문 전송 직전의 서버 동의 재확인과 기존 RPC 행 잠금은 변경하지 않았다. 테스트 오류에는 단계와 연결 상태의 **불리언**만 남기며 원문·토큰·키는 기록하지 않는다.

최종 수정 후 프로젝트 전용 QA 스택 중지·재기동 **3/3 PASS**, 두 세션 동의 철회·연결 해제·재연결 로컬 통합 **2/2 PASS**였다. 이 수치로 모든 연결 조건의 안정성을 단정하지 않는다. 관련 로그는 `/private/tmp/pogeunmungo_09_extension_cold_1.log`부터 `_3.log`, `/private/tmp/pogeunmungo_09_privacy_local.log`에 있다. 합성 계정 11개를 QA DB에서 삭제했고 이 스택만 백업을 보존하며 중지했다. 시작 로그에는 로컬 키가 포함될 수 있으므로 PR과 보고서에는 첨부하지 않았다.

## 최종 검증 범위

| 검증 | 실제 결과 |
|---|---|
| Dart format, `flutter analyze --no-pub` | PASS, analyze 0 issues |
| 전체 `flutter test --no-pub` | **826 PASS / 0 FAIL / 3 SKIP**, #46 `672126b`까지의 통합 코드 |
| #46 최종 `9ce801e` 추가 변경 | analyze PASS, TogetherPage 테스트 **11/11 PASS**; 전체 테스트 재실행은 NOT RUN |
| 실제 앱 iOS 시뮬레이터 E2E | 게스트 1 PASS, 합성 계정 인증 사용자 1 PASS; #46 `672126b`까지의 코드 |
| `flutter build ios --simulator --debug --no-pub` | PASS; #46 `672126b`까지의 코드 |
| pgTAP / Auth·Data API | 이번 단계 NOT RUN; 08 단계 기준 89/89 및 71/71, 제품 DB 변경 없음 |
| diff·민감정보 | `git diff --check` PASS, JWT·비밀키 패턴 0, 민감 경로 0 |
| 실제 iPhone | NOT RUN, 연결된 기기 없음 |

## 병합 순서와 남은 차단 요소

팀원 제안대로 **#45 → #46 → #47 재비교·리뷰** 순서다. #45에 #42 변경이 이미 포함되므로 중복 병합 여부를 확인한다. #47은 현재 develop 대상이어서 #45/#46의 stacked 변경도 diff에 함께 표시된다. 앞선 PR이 병합되면 #47의 Domain A 고유 변경과 충돌을 다시 확인해야 한다. 어느 PR도 자동 병합하지 않았다.

#37이 develop에 병합되지 않아 `SupabaseRecommendationHistoryRepository`는 **BLOCKED**다. 중복 스키마나 선행 미승인 제품 코드를 만들지 않았다. #37 이후 도서 ID·버전, 멱등성, 단회 응답, RLS 및 계정 전환 경합 검증이 필요하다. 실제 iPhone Keychain·오디오, 팀원 담당 F05~F07/L03 시각 검수·청취 품질, 신규 에셋 사용 권리·디자인 승인, 개인정보 삭제·백업 정책도 출시 전 차단 요소다.
