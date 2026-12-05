# Domain A 병렬 개발 및 제품 완성도 검수

작성일: 2026-12-05 · 브랜치: `feature/librarian-user-data-completion` · 기준: `origin/develop` `39af8e846e2add1e8f6ecc13bf1323147be0f39a`

## 1. Executive Summary

**판정: PARTIAL — Domain A 기능 개발과 로컬 보안 검증은 진행 가능하지만, 실제 개인정보 서버 저장 및 서비스 출시 승인은 불가.** 기존 구현을 보존하면서 추천 응답 중복 처리, 추천 근거 선택, 몽글 대화 화면을 보완했다. 전체 Flutter 테스트 734 PASS / 3 SKIP, 정적 분석, iOS Simulator Debug 빌드, 격리된 로컬 제품 DB pgTAP 60 PASS 및 실제 Auth/Data API assertion 71 PASS를 확인했다. 실기기 Keychain, 정책 승인, 도서 교차 검수 및 PR #37의 추천 이력 서버 스키마가 남아 있다.

## 2. 초기 저장소 및 통합 상태

원래 작업 폴더 `/Users/choimin/Desktop/Pogeunmungo`에는 미커밋 아트가 있었다. 이를 건드리지 않고 `/private/tmp/pogeunmungo-librarian-user-data-completion` 독립 worktree를 `origin/develop`에서 생성했다. `origin/main`은 `a31c9e51ce8e7b1811e20c973d437feeeb1cc235`였다. PR #34·#35·#41은 병합됨을 확인했다. 개발 기준에는 #28·#29·#30도 병합되어 있다. 오픈 PR #32·#33·#37·#38·#39·#40은 변경하지 않았다. #37의 `recommendation_history`는 충돌 상태의 미병합 PR이므로 이번 작업에서 중복 테이블이나 서버 어댑터를 만들지 않았다.

기준 문서: [제품 명세](../PRODUCT_SPEC_V2.md), [Foundation 합의](FOUNDATION_REVIEW_DECISIONS.md), [도메인 계약](DOMAIN_CONTRACTS.md), [DB 계약](DATABASE_CONTRACT.md), [보안 계약](SECURITY_CONTRACT.md), [팀 개발 가이드](TEAM_DEVELOPMENT_GUIDE.md), [디자인 참조](../design/README.md). Team Handoff V2 ZIP과 C01 원본 화면은 읽기 전용으로 확인했다.

## 3. 작업 전 기능별 상태

| 영역 | 초기 판정 | 근거 및 경계 |
| --- | --- | --- |
| 게스트·Auth·Keychain | IMPLEMENTED_UNVERIFIED | Auth UI, SupabaseAuthRepository, iOS Keychain 저장 코드와 테스트 존재. 실기기 복원·갱신·로그아웃 검증 없음. |
| 몽글 대화 | PARTIAL | 상태 머신·선택형 감정/휴식·안전 안내·동의 분기·애니메이션 존재. 화면은 승인 C01과 차이가 큼. 자동 위기 탐지 구현 아님. |
| 추천 | PARTIAL | Book/BookReason 계약, 카탈로그 게이트, 합성/검수 카탈로그 연동 존재. 단일 조건 일치가 이중 조건 일치보다 앞서면 먼저 선택됨; 빠른 반복 응답 처리 부족. |
| 채팅 기록·설정 | IMPLEMENTED_UNVERIFIED | 로컬 메모리 및 Supabase Repository와 consent RPC 존재. 운영 개인 데이터 OFF; 실기기/원격 검증 없음. |
| 추천 이력 | PARTIAL | 메모리 이력은 동작. 제품 서버 이력은 미병합 #37에 의존. |
| 휴식·나만의 방 | PARTIAL | F01 휴식, 타이머, 화면 복귀, 오디오 인터페이스는 존재. 독립된 개인 방 완성 화면/정책, 권리 확인 음악은 없음. 팀원 오디오 엔진 영역은 수정하지 않음. |
| 서점·이동·카탈로그·오디오 엔진 | OUT_OF_SCOPE | 대영 담당. 인터페이스와 테스트만 확인. |

기존 전체 기준은 `flutter test --no-pub --reporter expanded` **730 PASS / 3 SKIP**이었다. Skip 세 건은 `LOCAL_SUPABASE_URL`과 `LOCAL_SUPABASE_KEY`가 지정되지 않은 로컬 통합 테스트이며, 통과로 간주하지 않았다.

## 4. 실제 구현 완료 내용과 변경 이유

- [추천 엔진](../../lib/features/recommendation/domain/recommendation_engine.dart): 감정과 휴식 목적 모두에 맞는 책을 한 가지만 맞는 책보다 우선한다. 가중치를 임의 확정하지 않고 기존 카탈로그 순서로 동점을 처리한다. 0점 후보는 여전히 추천하지 않는다.
- [추천 화면](../../lib/features/recommendation/presentation/recommendation_page.dart): 수락/거절/재추천의 중복 입력을 막고 이력 저장 실패 시 현재 카드를 유지해 재시도할 수 있게 했다. 예외 원문을 UI에 노출하지 않고 공통 오류 메시지로 바꾼다. 추천 이력과 책장 저장은 계속 분리한다.
- [몽글 대화 화면](../../lib/features/librarian/presentation/librarian_page.dart): 기존 상태 머신과 애니메이션을 유지하면서 C01의 캐릭터 중심 화면, 상단 종료/안전 안내, 하단 대화 시트로 구성했다. 작은 iPhone 높이에서 선택지를 스크롤할 수 있다. 저장 동의 제어와 화면 이탈 시 정지 경로는 유지한다. 승인 원본을 변경하거나 새 아트를 만들지 않았다.
- [추천 테스트](../../test/features/recommendation/recommendation_book_card_test.dart), [엔진 테스트](../../test/features/recommendation/recommendation_engine_test.dart), [대화 테스트](../../test/features/librarian/librarian_page_test.dart), [앱 여정 테스트](../../test/widget_test.dart): 이중 조건 우선, 응답 중복/실패/재시도, 작은 화면, 대화 종료 후 서점 복귀를 검증한다. 기존 검증 의미를 삭제하지 않았다.

추천 코드 커밋 `a41b243` · 대화 UI 코드 커밋 `cf4dcfc`. 신규 패키지, 마이그레이션, 원본 에셋 및 팀원 담당 파일 변경은 없다.

## 5. 작업 전후 비교

추천 선택은 첫 번째 단일 일치 책을 즉시 반환하던 방식에서 최대 2개 조건을 만족하는 책을 먼저 고르는 방식으로 바뀌었다. 추천 수락/거절 실패 시 카드가 사라질 수 있던 흐름은 원래 카드를 보존하고 재시도할 수 있게 바뀌었다. 대화 화면은 기본 AppBar/ListView에서 분리된 배경·캐릭터·Flutter 대화 위젯으로 바뀌었다. 저장 및 인증의 운영 정책은 변경하지 않았다.

## 6. 검증 결과

| 검증 | 실제 결과 |
| --- | --- |
| `dart format --output=none --set-exit-if-changed` (변경 Dart) | PASS, 7개 파일 변경 없음 |
| `flutter analyze --no-pub` | PASS, No issues found |
| `flutter test --no-pub --reporter expanded` | **734 PASS / 0 FAIL / 3 SKIP** (기준 730 PASS / 3 SKIP) |
| `flutter build ios --simulator --debug --no-pub` | PASS, `Runner.app` 생성 |
| `xcrun simctl install/launch` | PASS, iPhone 14 Pro Simulator에서 A02 입장 화면 확인 |
| `git diff --check` | PASS |
| iPhone 실기기 조작/Keychain/청취/성능 | NOT_RUN |
| C01·F01 시뮬레이터 직접 탭 및 캡처 | NOT_RUN; 위젯/여정 테스트로만 경로 확인 |

실제 시뮬레이터 [A02 캡처](captures/parallel_domain_completion/A02_simulator.png)는 앱 기동과 입장 레이아웃의 증거다. C01 캡처는 성공적인 에셋 렌더 검증을 확보하지 못해 포함하지 않았다. C01 시각 일치도를 VERIFIED로 판정하지 않는다.

## 7. Supabase 및 보안 검증

기존 프로젝트/다른 Docker 볼륨을 유지하기 위해 `/private/tmp/pogeunmungo-domain-a-completion-stack`에 프로젝트 ID `pogeunmungo-domain-a-completion-qa`, 5592x 포트의 별도 로컬 스택을 구성했다. develop의 네 마이그레이션을 새 DB에 재현했다. `supabase --workdir ... test db`는 **pgTAP 60 PASS** (Domain A consent, Domain A 제품 보안, Domain B books/bookshelf, POC). 기존 `tool/domain_a_04_api_test.py`를 별도 임시 복사본에서 해당 로컬 포트로 바꾸어 합성 `example.invalid` 계정으로 실행한 Auth/Data API 검증은 **71 PASS**였다. 사용자 A/B 격리, anon 차단, 동의 RPC, 중복/삭제 및 JWT 경로를 포함한다. 관리자 권한 호출을 일반 사용자 RLS의 증거로 사용하지 않았다.

Flutter의 로컬 통합 테스트 세 건은 이번 전체 테스트에서 환경 변수 미설정으로 **SKIP**이었다. 따라서 Flutter에서 새 격리 스택까지의 end-to-end 연동 완료는 주장하지 않는다. 실제 개인정보 서버 저장과 운영 환경 접근은 계속 OFF. 자연 JWT 만료, 기기별 Keychain, 백업 삭제 및 운영 서버 RLS는 NOT_RUN 또는 정책 미확정이다. access JWT의 잔여 효력 때문에 민감 읽기/쓰기에는 별도 세션 유효성 검사가 필요하다는 [보안 계약](SECURITY_CONTRACT.md)을 유지한다.

## 8. UI/UX 및 담당 경계

Team Handoff V2의 C01 원본과 구현 구조를 비교했다. 캐릭터와 하단 대화 패널의 방향은 맞췄으나 픽셀 단위 배치, 전용 카운터 레이어, 실기기 작은 화면 및 접근성 실측은 남았다. 기존 79개 원본 UI와 승인 에셋은 변경하지 않았다. 게스트 입장 화면만 시뮬레이터에서 직접 확인했다. 화면 전체 PNG를 UI로 사용하지 않는다.

공통 오디오 연결은 기존 `AudioController`, `SfxScope` 및 `SfxId`를 그대로 쓴다. 휴식 진입/종료는 `guest_journey_page.dart`의 `_openRest` 경로, 장면별 음악·효과음과 설정 소유권은 팀원 영역이다. 추가 오디오 계약이 필요하면 대영 담당 PR에서 합의한다. 이번 브랜치의 BGM, SFX 엔진, 카탈로그, 공간, DB 공통 스키마 수정은 **0건**이다.

## 9. 남은 차단 요소와 다음 통합 작업

1. **BLOCKED:** #37 추천 이력 제품 스키마·RLS가 병합되지 않았다. 책 ID/카탈로그 버전 외래 키와 단회 응답을 팀 리뷰 후 별도 Domain A Repository PR로 연결한다. 메모리 이력을 서버 완료로 표현하지 않는다.
2. **BLOCKED:** Keychain 저장·복원·갱신·로그아웃, 계정 전환, 세션 잔여 JWT와 개인정보 삭제를 iPhone 및 두 세션에서 검증해야 운영 개인 데이터 OFF를 해제할 수 있다. 로그·캐시·백업 삭제 정책도 팀 합의 대기다.
3. **PARTIAL:** 도서 15권은 [도서 검수 보고서](BOOK_REVIEW_REPORT.md)의 범위까지 반영됐다. ISBN/서지 세부 사항의 추가 교차 검수와 최민 리뷰가 필요하며, 원본 카탈로그 수정은 대영 담당이다.
4. **PARTIAL:** C01의 시각 일치도, 전체 화면 직접 조작, F01 개인 방 정책·권리 확인 음원 및 접근성 실기기 검증은 미완료다. 오디오 구현은 팀원 담당이다.
5. **CROSS-DOMAIN:** 최신 develop 및 #32/#38 충돌, #39 도서 여정과의 재통합 검증을 PR 리뷰 시 실시한다. 이 브랜치에는 팀원 코드 변경이 없다.

## 10. 브랜치·PR·검증 명령

브랜치 `feature/librarian-user-data-completion`, 구현 커밋 `a41b243`, `cf4dcfc`. 검토용 [Draft PR #42](https://github.com/Minimin0/Pogeunmungo/pull/42)를 생성했다. 보고서가 포함된 최종 HEAD SHA는 PR의 `headRefOid`와 최종 인계 메시지에서 확인한다. 원격 develop 병합은 하지 않는다.

실행 명령: `git fetch origin --prune`; `flutter pub get --offline`; `flutter test --no-pub --reporter expanded`; `flutter analyze --no-pub`; `flutter build ios --simulator --debug --no-pub`; `xcrun simctl install booted .../Runner.app`; `xcrun simctl launch booted dev.example.pogeunmungo`; `supabase --workdir /private/tmp/pogeunmungo-domain-a-completion-stack start`; `supabase --workdir ... test db`; 로컬 API 테스트 임시 복사본 실행; `git diff --check`. 검증 로그는 `/private/tmp/pogeunmungo_parallel_*`에만 존재하며 Git에는 비밀 정보나 테스트 계정을 저장하지 않았다.

상태 구분: 이번 추천 로직·대화 UI·위젯 회귀는 VERIFIED. Flutter→제품 서버 실연동과 C01 시각 일치는 IMPLEMENTED_UNVERIFIED/PARTIAL. 추천 이력 서버 저장은 BLOCKED. 실기기 Keychain·운영 보안·전체 사용자 여정 실기기 검증은 NOT_RUN.
