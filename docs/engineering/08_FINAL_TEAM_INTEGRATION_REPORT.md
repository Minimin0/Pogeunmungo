# 08 — 최종 팀 통합 및 제품 검수

작성일: 2026-12-07 (KST)

검토 코드: `integration/domain-a-phase08` / `a331595fb51df27c3166dcf4e47fdcffc99e95ff`

판정: **로컬 통합 후보 확보, 원격 병합 및 출시 보류**

## 최신 기준과 통합 범위

`origin/develop`은 `39af8e846e2add1e8f6ecc13bf1323147be0f39a`다. #37은 OPEN/MERGEABLE (`4fbf6ac`), #42는 OPEN/Draft (`effc42b`), #45는 OPEN/MERGEABLE (`b82c23e`), #46은 OPEN/MERGEABLE (`7f3c2f7`, base `integration/domain-b-20261205`)이다. 원격 PR이나 브랜치는 수정하지 않았다.

#46의 `7f3c2f7`에서 격리 worktree `/private/tmp/pogeunmungo-phase08-integration`를 만들고 Domain A `feature/domain-a-privacy-reliability` (`74a30e9`, 개인정보 수정 `c0c889e`)를 한 번만 병합했다. 두 브랜치는 `effc42b`를 공통 조상으로 가지며 #45에는 그 이전 #42 코드가 이미 포함된다. Git의 merge 결과 문서·통합 테스트·개인정보 수정은 자동으로 보존되었고, 텍스트 충돌은 `lib/app/guest_journey_page.dart` 한 파일이었다. 여기서는 #46의 `MyRoomPage`/`TogetherPage` 및 장면 오디오 전환을 채택했다. 구 `RestPage` 경로의 타이머만 별도 연결했다. 기존 공간, 도서, 오디오 엔진 및 원본 에셋 파일은 변경하지 않았다.

## 실제 보완

- `MyRoomPage`에서 기존 `RestTimer`를 사용한다. 15·30·60분 선택, 시작·일시정지·재개·취소, 절대 종료 시각을 공유 `AudioController`에 전달한다. 만료 시 음악·자연음을 멈추고 `audio.setEndsAt(null)`을 실행한다. 이탈 시 타이머와 종료 시각을 해제한다. 서점과 추천 화면은 `GuestJourneyPage`의 기존 `_openRest`, 열람 책상은 `AppRoutes.rest`/`screen_hosts.dart`를 통해 같은 `MyRoomPage`에 도달한다. 별도 오디오 엔진은 없다. 팀원이 P1로 표시한 타이머 UI를 채택할지는 **팀 리뷰 대기**이며 이 변경은 격리 후보에만 있다.
- 기존 실제 제품 진입 E2E에서 구 `RestPage` 기대를 `MyRoomPage`와 동등한 타이머 조작으로 교체했다. 첫 실행은 새 타이머 패널을 닫지 않은 테스트 동작 때문에 실패했고, 명시적 닫기 버튼과 해당 조작을 추가해 재실행에서 통과했다. 검증 의미를 삭제하지 않았다.
- #46의 `TogetherPage`와 `LocalTogetherRoomSource`, 기존 `InteractionId`는 유지했다. 표시되는 24명은 실제 접속자가 아니라는 점을 `로컬 시연 · 가상 참여자`로 표시했다. 실제 통신/서버 동기화는 추가하지 않았다.
- Domain A의 몽글 대화, 추천, 인증, 대화 기록 및 `c0c889e`의 서버 현재 동의 재확인 로직은 병합됐다. 동의 확인 불가 시 원문 전송을 막는 fail-closed 정책은 유지했다.

## 추천 이력 서버 연동

#37은 아직 develop에 병합되지 않았다. 지시된 선행 조건에 따라 제품 `SupabaseRecommendationHistoryRepository`는 **BLOCKED**다. 격리 QA DB에 #37 스키마가 있어 pgTAP으로 검증한 사실과 제품 코드에 의존성을 채택한 사실은 구분한다. 게스트 메모리 이력은 유지된다. #37 병합 후 기존 스키마·RLS를 기준으로 저장/조회, 멱등성, 단회 응답, 카탈로그 버전 및 계정 전환 경합을 구현·검증해야 한다. 운영 개인정보 저장은 OFF다.

## 실제 검증

| 항목 | 결과 | 근거 |
|---|---|---|
| `flutter analyze --no-pub` | PASS, 0 issues | `/private/tmp/pogeunmungo_08_final_analyze.log` |
| `flutter test --no-pub` | **825 PASS / 0 FAIL / 3 SKIP** | `/private/tmp/pogeunmungo_08_final_flutter.log`; 3건은 기본 실행에서 로컬 Supabase 설정이 없는 통합 테스트 |
| 나만의 방 타이머 위젯 | 8 PASS, 신규 시각·상태 검사 포함 | `/private/tmp/pogeunmungo_08_timer_test.log` |
| 게스트 실제 앱 E2E | 최종 1 PASS; 최초 1 FAIL 후 패널 닫기 수정 | `/private/tmp/pogeunmungo_08_guest_e2e.log`, `_retry.log`; iPhone 14 Pro 시뮬레이터 |
| 인증 사용자 실제 앱 E2E | 1 PASS, 합성 계정 | `/private/tmp/pogeunmungo_08_authenticated_e2e.log`; iPhone 14 Pro 시뮬레이터 |
| 개인정보 로컬 Flutter 연동 | 설정/대화 1 PASS; Realtime 최초 1 FAIL, 단독 재실행 1 PASS 및 후속 5/5 PASS | `/private/tmp/pogeunmungo_08_privacy_local.log`, `_realtime_recheck.log`, `_realtime_repeat_*.log` |
| 로컬 Auth/Data API | 71/71 PASS, 합성 JWT/A·B 사용자 | `/private/tmp/pogeunmungo_08_api.log` |
| pgTAP | 최신 #45 fixture 파일 26/26 PASS + 나머지 4개 파일 63/63 PASS = 89/89 | `/private/tmp/pogeunmungo_08_pgtap_fixed_fixture.log`, `_other.log` |
| `flutter build ios --simulator --debug --no-pub` | PASS | `/private/tmp/pogeunmungo_08_ios_build.log` |
| format, diff, 비밀·에셋 범위 | PASS | 변경 Dart format, `git diff --check`; 추가/수정 에셋 0, JWT/비밀키 패턴 0 |
| 실제 iPhone | NOT_RUN | 연결된 실기기 없음 |

QA 복사본에 남아 있던 **구** `domain_b_books_bookshelf_test.sql`을 그대로 실행하면 시드 15권과 fixture 2권을 혼동해 87/88로 실패한다 (`/private/tmp/pogeunmungo_08_pgtap.log`). 후보의 최신 #45 파일을 지정해 같은 격리 DB에서 다시 실행했으며 이 파일 26/26이 통과했다. 이 두 결과를 합쳐 “첫 실행 통과”라고 표현하지 않는다. QA 스택의 합성 `phase07-*`/`domaina07-*` 계정 9개를 삭제했고, 해당 프로젝트 전용 스택만 백업을 보존하며 중지했다.

Realtime 최초 실패는 `Consent event did not arrive`였다. 스택 재기동 직후의 준비 지연 가능성은 있지만 원인을 확정하지 않았다. 그 뒤 단독 및 연속 5회 통과는 정상 경로의 재현 근거일 뿐 **냉시작 안정성 완료** 근거는 아니다. 출시 전 재기동 직후 연결 준비와 동의 이벤트 경합을 재검증해야 한다.

## 인계와 병합 판단

통합 코드는 현재 **로컬** `integration/domain-a-phase08`에 있다. 원격 브랜치/PR은 생성하지 않았고 #37/#42/#45/#46을 닫거나 병합하지 않았다. 팀원이 검토하려면 사용자 허용을 받은 뒤 우리 소유 통합 후보 브랜치를 push하고 Draft PR을 만들어야 한다. 권장 순서는 #45의 기존 #42 포함 범위 확인 → #46의 stacked 변경 검토 → 이 후보의 개인정보 수정·타이머 연결·시연 표시 검토다. #37은 별도 DB PR로 먼저 검토·병합해야 추천 이력 제품 연동이 가능하다. 중복 #42 적용이나 팀원 브랜치 직접 수정은 피한다.

**개별 후보 리뷰는 가능, develop 병합 권고는 보류.** 팀원의 MyRoom 타이머 UI/P1 범위 승인, #37 병합, Realtime 냉시작 실패 원인 검증, 실제 iPhone Keychain·오디오·화면 검수 및 개인정보 삭제/백업 정책 결정이 남았다. 사용자 승인 없는 원격 병합·운영 DB 변경은 하지 않았다.
