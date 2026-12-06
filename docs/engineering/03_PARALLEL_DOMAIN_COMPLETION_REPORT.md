# Domain A Development 03 — 통합 준비와 실행 검수

작성: 2026-12-06 · 브랜치: `feature/librarian-user-data-completion` · 기준 `origin/develop` `39af8e846e2add1e8f6ecc13bf1323147be0f39a` · [Draft PR #42](https://github.com/Minimin0/Pogeunmungo/pull/42)

## 1. Executive Summary

**판정: PARTIAL.** [2차 보고서](02_PARALLEL_DOMAIN_COMPLETION_REPORT.md) 이후 F01 휴식 타이머의 15·30·60분 선택, 사용자 조작 일시정지·재개·취소, 절대 종료 시각과 종료 표시를 구현했다. 로컬 대화 저장 통합 테스트의 Realtime 구독 경합을 재현하고 테스트가 구독 준비를 명시적으로 확인하도록 보완했다. 전체 Flutter **736 PASS / 0 FAIL / 3 SKIP**, 별도로 실행한 로컬 Flutter 통합 **3 PASS**, 격리 DB pgTAP **88 PASS**, 기존 Auth/Data API **71 PASS**, PR #37 이력 API **14 PASS**, 정적 분석과 iOS Simulator Debug Build **PASS**다.

PR #37은 여전히 미병합·충돌 상태이므로 제품용 추천 이력 서버 Repository는 **BLOCKED**다. A02는 기본 앱에서 기동·캡처했다. F01은 변경된 실제 Flutter 위젯을 독립 실행해 캡처했고, C01은 2차 작업의 독립 캡처를 재사용했다. 컴퓨터 UI 조작 도구의 native pipe 시작 실패로 **시뮬레이터에서 직접 탭한 전체 사용자 여정은 NOT_RUN**이다. 실제 개인정보의 운영 저장과 출시는 승인할 수 없다.

## 2. 현재 PR·브랜치 상태와 이전 대비 변경

`git fetch origin --prune` 후 develop SHA는 위와 같았다. #42는 `OPEN/Draft/MERGEABLE`, #37은 `OPEN/CONFLICTING` (`52192ae3018fb9282a5e21050536c7afbbb9219a`). #32·#38은 충돌, #33·#39·#40은 병합 가능. 신규 #43(팀원 오디오), #44(공간), #45(통합)은 열려 있다. #45는 #33/#38/#39/#40/**이전 #42**/#43/#44를 포함하며 `guest_journey_page.dart` 등을 변경한다. 이번 #42 후속 커밋은 #45에 자동으로 들어가지 않는다. 두 PR을 일괄 병합하지 말고 대영 담당자와 적용 순서·중복 변경을 리뷰해야 한다. 원래 바탕화면 작업 트리의 미커밋 아트는 보존했다.

`git merge-tree --write-tree origin/develop origin/feature/domain-b-recommendation-history` 결과 #37의 유일한 내용 충돌은 `docs/engineering/DATABASE_CONTRACT.md`다. develop의 최신 도서·시드 설명을 보존하고 #37 이력 계약을 합쳐야 한다. #42의 현재 커밋은 develop 기준 로컬 merge-tree에서 충돌이 없다. 팀원 브랜치와 원본 카탈로그를 변경하지 않았다.

## 3. 추천 이력 서버 Repository — BLOCKED

develop에는 `recommendation_history`가 없다. #37의 미병합 SQL을 **격리된 QA 스택에만** 적용해 다음 계약을 검증했다: `(user_id, request_id)` UNIQUE, `book_id` FK와 `catalog_version` 검증, 제안 INSERT 시 `response IS NULL`, 단회 accepted/declined UPDATE, 사용자 소유권·활성 세션 RLS, anon 거부. 5개 pgTAP 파일 **88/88 PASS**, 검수 시드와 합성 A/B 계정의 직접 Data API **14/14 PASS**. 다른 사용자의 조회·응답, 오래된 버전, 소유자 위조, 중복 요청, 로그아웃 JWT의 읽기 차단을 포함한다. 이 결과는 **PR #37 리뷰 근거**이며 미병합 스키마에 의존하는 Dart 코드를 #42에 넣을 근거가 아니다.

병합 후 적용 예정: `lib/features/recommendation/data/supabase_recommendation_history_repository.dart`에서 기존 [MemoryRecommendationHistory](../../lib/features/recommendation/data/memory_recommendation_history.dart)의 `recordOffer/list/respond` 의미를 유지한다. 인증 사용자만 서버로 보내고 게스트는 메모리 저장소를 유지한다. 동일 request ID 재시도는 기존 행의 book ID·catalogVersion을 대조하고, 다른 책을 같은 ID로 쓰는 요청은 충돌로 처리한다. 응답은 서버 단회 전이 결과를 재조회해 확인하며, 로그아웃·계정 전환 뒤 늦은 결과는 세대 번호로 폐기한다. UI의 이력 조회/로딩/실패와 A/B RLS, 네트워크 오류·재시도, 카탈로그 버전, 요청 멱등성을 별도 Repository/로컬 통합 테스트로 검증한다. 감정 원문·거절 이유·추천 이유 원문은 서버에 저장하지 않는다. 제품 DB migration 중복 작성과 운영 저장 활성화는 하지 않았다.

## 4. 개인 휴식 공간과 타이머 — PARTIAL

[제품 명세](../PRODUCT_SPEC_V2.md)의 F07과 디자인 F01은 같은 공간이다. 기존 `_openRest` → `RestPage` 경로, `AudioController`, `SfxScope`, 무음 기본값을 유지했다. [RestTimer](../../lib/features/rest/domain/rest_timer.dart)는 기존 절대 종료 시각을 유지하면서 남은 시간의 일시정지·재개, 취소, 종료 상태를 제공한다. [RestPage](../../lib/features/rest/presentation/rest_page.dart)에서 15·30·60분을 고르고, 진행 중에는 시간 변경을 막고, 일시정지 시 오디오 종료 시각을 해제했다가 재개 때 다시 설정한다. `_openRest`의 기본값을 10분 임시 값에서 15분으로 바꾸고 타이머 종료 후 오디오 종료 시각도 지운다. 화면 이탈 시 기존 타이머·오디오 정리를 유지한다. 실제 음원이 없는 상태에서 자동 재생은 없다.

테스트는 30분 선택, 일시정지·재개·취소, 앱 비활성화·복귀, 이미 지난 절대 시각의 단회 종료, 작은 390×667 화면, 전체 게스트 위젯 여정을 확인했다. **남은 범위:** 명세의 종료 페이드아웃 및 백그라운드 지속·화면 재진입 후 복구 정책은 P1 오디오/수명주기 계약과 실기기 검증에 의존한다. 현재 타이머는 이 화면의 세션 한정이며 화면을 나가면 취소된다. `AppRoutes.rest`의 독립 명명 라우트는 아직 placeholder여서 열람 책상의 `onRest` 경로는 실제 휴식 화면에 연결되지 않는다. 이는 공통 라우트와 팀원 #45의 오디오 전환 변경을 함께 검토해야 하는 **CROSS-DOMAIN CHANGE REQUIRED**다. 현재 공간의 `_openRest`와 추천 화면의 휴식 경로는 동작한다. P1 전체 완료로 판정하지 않는다.

## 5. 실제 사용자 여정과 화면 검수

기본 `Runner.app`를 iPhone 14 Pro Simulator에 설치·기동해 [A02 직접 캡처](captures/domain_a_03/A02_product_app.png)를 확보했다. [F01 타이머 변경 화면](captures/domain_a_03/F01_timer_harness.png)은 임시 실행 대상에서 실제 `RestPage`를 실행한 캡처다. [C01 기존 캡처](captures/domain_a_02/C01_simulator_harness.png)도 독립 실행이다. 임시 실행 Dart 파일은 제거했고 기본 앱을 다시 설치했다. 검수 ZIP의 `VISUAL_COMPARISON.html`은 원본 A02/C01/F01과 위 캡처를 **별도 파일 그대로** 나란히 표시한다. ZIP 경로는 최종 인계 메시지에 기록한다.

| 화면/흐름 | 증거 | 실제 판정 |
| --- | --- | --- |
| A02 기본 앱 기동 | 위 직접 캡처, iOS 빌드 로그 | VERIFIED. 승인 원본보다 상단 여백/안내 문구·버튼 구성 차이. |
| B01 접근 → C01 → 감정/쉼 → 추천 수락·거절·재추천 | `test/app/guest_journey_test.dart` 등 위젯 테스트 | 테스트 경로 VERIFIED, **시뮬레이터 직접 탭·화면별 캡처 NOT_RUN**. |
| C01 시각 | 2차 독립 캡처 | PARTIAL. 승인 원본보다 캐릭터/카운터 크기와 대화 패널 배치 차이. |
| F01 시각·타이머 | 변경 화면 독립 캡처, 타이머 단위·위젯 테스트 | 타이머 로직 VERIFIED, 앱 직접 탭/스크롤 NOT_RUN. 원본 F01의 LP 선택 카드·상단 음량 조작·자연음 버튼과 현재 화면이 다름. 음원/오디오 UI는 대영 담당 계약에 의존. |
| 로그인 → 기록 → 로그아웃 | 로컬 Auth/Repository 별도 테스트 | 서버 경로 일부 VERIFIED, **앱 안 직접 탭·실기기 Keychain NOT_RUN**. 환경 변수를 주지 않은 기본 빌드는 게스트 전용. |

자동 UI 도구가 이번에도 native pipe를 시작하지 못했다. 시뮬레이터 스크린샷만으로 전체 여정을 PASS 처리하지 않는다. [직접 조작 가이드](02_DOMAIN_A_DEVICE_VERIFICATION_GUIDE.md)에 화면별 순서와 기대 결과를 추가했다. 작은 화면/키보드/VoiceOver/Reduce Motion의 실제 조작 캡처는 NOT_RUN. 승인 원본과 에셋의 픽셀은 바꾸지 않았고 전체 화면 PNG를 Flutter UI로 대체하지 않았다.

## 6. 도서·실기기·개인정보 후속 검수

최신 `assets/data/books.reviewed.json`과 `supabase/seeds/books_reviewed.sql`은 15권 ID·ISBN이 일치하고 catalogVersion `2026.12.05-v1`을 유지한다. 15개 UUID는 중복 없고 ISBN-13 체크섬은 15/15 유효하며 모든 도서에 기본 추천 이유와 감정/휴식 태그가 있다. 그러나 『불편한 편의점』 `9791161571195`는 [국회도서관 전자자료](https://dl.nanet.go.kr/search/searchInnerDetail.do?controlNo=MONO12023000031090) 및 [국토연구원 도서관의 판형 구분](https://library.krihs.re.kr/library/10140/contents/7624577)에 따르면 전자책 ISBN이다. 기존 [BOOK_REVIEW_REPORT](BOOK_REVIEW_REPORT.md)은 이를 인쇄 일반판으로 기록한다. 대영 담당자에게 [PR #37 코멘트](https://github.com/Minimin0/Pogeunmungo/pull/37#issuecomment-7456369577)로 검토를 요청했으며, 판형·출간일·JSON·시드·버전·기존 UUID 호환성을 함께 결정해야 한다. 감정 태그와 개인화 추천 문구의 **실제 책 내용 전수 검증은 NOT_RUN**이며 사람이 최종 검수해야 한다.

`xcrun devicectl list devices`에는 시뮬레이터만 있고 실제 iPhone이 없다. Keychain 복원·갱신·로그아웃 제거, 앱 재시작, A/B 전환, 잔여 JWT, 네트워크 복구, 발열/성능/청취는 **NOT_RUN**. 운영 Supabase·실제 개인정보·원격 migration은 변경하지 않았다. 합성 계정과 별도 로컬 스택만 사용했고 QA 스택의 테스트 데이터는 검증 후 중지한다.

**승인 대기 정책과 선택지:** 저장 동의 철회 전 기록은 즉시 삭제(프라이버시 우선, 되돌릴 수 없음) 또는 사용자가 직접 삭제할 때까지 보존(회복 가능, 잔여 데이터 증가). 계정 삭제는 모든 개인 행과 인증 세션의 서버 삭제를 확인해야 하며 백업 보존 기간·복원 후 삭제 재적용 기간을 승인해야 한다. 로그·캐시·분석 수집 범위와 보존 기간도 결정 전까지 원문 저장 경로를 운영에서 OFF로 둔다. 잔여 JWT 즉시 차단은 현재 `private.active_session()` 재검증을 개인 읽기·쓰기 전체에서 실기기/실제 API로 확인해야 한다. 대안인 짧은 JWT 만료는 잔여 접근 시간을 허용하는 정책이므로 즉시 폐기라고 표현할 수 없다. 이전 민감 대화는 추천 입력으로 자동 전달하지 않는다.

## 7. 검증 결과와 재현 근거

| 검증 | 결과 |
| --- | --- |
| `dart format --output=none --set-exit-if-changed` 변경 Dart 6개 | PASS, 변경 없음 |
| `flutter analyze --no-pub` | PASS, No issues found |
| `flutter test --no-pub --reporter expanded` | **736 PASS / 0 FAIL / 3 SKIP**. 2차 기준 735/3보다 타이머 단위 테스트 1개 추가 |
| 로컬 Flutter Auth/개인정보/동의 Realtime 3개 개별 실행 | **3 PASS** (`LOCAL_SUPABASE_URL/KEY`는 프로세스 인자에만 전달, 로그는 값 치환) |
| 격리 QA 마이그레이션 재현 + `supabase test db` | **88 PASS**. 처음에는 이전 시드 15권이 남아 기본 2권 assertion 1건 FAILED; QA DB만 `db reset --no-seed --yes` 후 전수 PASS |
| 기존 Auth/Data API · #37 이력 API | 각각 **71 PASS · 14 PASS**, 합성 A/B·직접 Data API, 운영 DB 아님 |
| `flutter build ios --simulator --debug --no-pub`, 앱 설치·A02 기동 | PASS |
| 로컬 Flutter 개인정보 통합 테스트 | 첫 실행 FAILED: Realtime 준비 전 저장 호출이 안전하게 거부됨. 구독 준비를 제한 시간 안에 확인하는 assertion 추가 후 재실행 PASS |
| `git diff --check`, 변경 범위, 에셋 SHA, 텍스트 비밀 패턴 | PASS. 팀원 공간·카탈로그·오디오 원본 및 승인 에셋 변경 없음 |
| 직접 탭한 전체 앱 여정, iPhone 실기기 | NOT_RUN |

로그는 `/private/tmp/pogeunmungo_domain_a_03_*`에만 있으며 비밀키·대화 원문을 저장소/검수 ZIP에 넣지 않는다. `supabase db reset`은 링크 없는 프로젝트 ID `pogeunmungo-domain-a-completion-qa`, API 포트 55921의 격리 QA DB에만 수행했다. 다른 로컬/원격 프로젝트와 볼륨은 변경하지 않았다. 테스트 수를 합산해 하나의 전체 E2E 통과로 표현하지 않는다.

## 8. 병합 판단과 다음 통합 작업

- **Domain A 기능 완료:** PARTIAL. 메모리 추천·선택형 대화·게스트 여정·세션 한정 타이머는 동작하나 서버 추천 이력과 실기기/전체 시각 검수는 남음.
- **PR #42 개별 병합:** Git 기준 MERGEABLE, 코드·테스트 리뷰 가능. 다만 Draft를 유지하며 #45가 이전 #42를 포함하므로 병합 순서와 `guest_journey_page.dart` 중복을 대영 담당자와 먼저 합의한다. 이번 커밋을 #45에 조용히 덮어쓰지 않는다.
- **전체 프로젝트 통합:** #37 계약 충돌, #45 중복 변경, `AppRoutes.rest` placeholder를 조율해야 한다.
- **운영 서버 배포/최종 출시:** BLOCKED. 실제 개인정보·Keychain·RLS/GRANT·삭제·백업 정책, 도서 ISBN/내용 검수, 음원 권리, 실기기 UX 검증이 남았다.

다음 순서: #37 작성자가 문서 충돌과 판형 정책을 정리해 리뷰받음 → #42/#45 병합 순서 및 휴식 라우트·장면 오디오 계약 합의 → #37 병합 후 별도 Domain A 추천 이력 Repository PR → 직접 조작한 시뮬레이터 캡처·실기기 보안 검증 → 운영 정책 승인. 사용자 승인 없이 병합하거나 운영 설정을 변경하지 않는다.

변경 코드 커밋: `18cecd5248ee50da9e174d9d37eef72acbd3c26b`. 보고서 자체를 담은 최종 커밋 SHA는 문서의 자기 참조가 불가능하므로 PR #42 `headRefOid`, 검수 ZIP의 `HEAD_SHA.txt`, 최종 인계 메시지에 기록한다. 검수 ZIP에는 이 보고서·[기존 실기기 가이드](02_DOMAIN_A_DEVICE_VERIFICATION_GUIDE.md)·원본 3화면·캡처 3화면·나란히 비교 HTML·SHA-256 목록만 포함한다.
