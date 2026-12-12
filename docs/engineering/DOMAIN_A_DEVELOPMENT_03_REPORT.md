# Domain A Development 03 — Settings, Recommendation History & Privacy Foundation

## 판정

**조건부 개발 완료.** 게스트 세션의 설정·추천 이력과 합성 데이터 기반 대화 기록 관리가 앱에 연결됐다. 실제 계정의 개인정보 서버 저장, 계정 삭제, 법적 문서 표시 및 출시는 아직 차단한다.

작업 브랜치: `feature/domain-a-settings-history` (격리 worktree `/private/tmp/pogeunmungo-domain-a-03`), 기준: `origin/develop` `c3242ed827800bf7804d207012291abcdb69f7b2`. 기능 커밋: `9782ba1` (`feat: add session settings and private history foundation`). 기존 주 작업 트리의 미커밋 아트 파일과 팀원 브랜치는 수정하지 않았다.

검토용 [Draft PR #26](https://github.com/Minimin0/Pogeunmungo/pull/26)을 `develop` 대상으로 생성했다. 승인 없는 병합은 하지 않았다.

## 기준 자료 및 의존성

- `AGENTS.md`, [제품 명세](../PRODUCT_SPEC_V2.md), [Foundation 합의](FOUNDATION_REVIEW_DECISIONS.md), [도메인](DOMAIN_CONTRACTS.md), [DB](DATABASE_CONTRACT.md), [보안](SECURITY_CONTRACT.md), [팀 가이드](TEAM_DEVELOPMENT_GUIDE.md), [Integration 03](ENGINEERING_INTEGRATION_03_REPORT.md)를 확인했다.
- `/Users/choimin/Downloads/Pogeunmungo_Team_Handoff_V2.zip`: `unzip -t` 통과. 내부 `Flow_Reference_V3/SCREEN_REGISTRY.csv` 84행, K01~K13 모두 확인. Phase03 색상 토큰과 K12·K13 이미지 원본을 확인했다. K01~K11의 최종 화면 PNG는 패키지에 없으므로 기능 상태와 공통 토큰에 맞춘 Flutter 위젯으로 구성했다. Review_Hold 에셋과 확인 전 NanumSquareRound 글꼴을 사용하지 않았다.
- PR [#20](https://github.com/Minimin0/Pogeunmungo/pull/20) 색상 토큰: OPEN, MERGEABLE, HEAD `8bb4409`. PR [#21](https://github.com/Minimin0/Pogeunmungo/pull/21) 설정 라우트: OPEN, CONFLICTING, HEAD `dc85612` (검사 시점). 두 커밋을 이 작업 브랜치에 로컬 적용했다: `55e9f64`, `f478490`. #21 충돌에서는 현재 `onGenerateRoute`의 Domain B 열람 경로와 Domain A 게스트 여정을 유지했다. 두 PR의 원본 브랜치는 건드리지 않았다. 병합 순서는 #20, #21의 충돌 해결·리뷰, 이 PR의 중복 diff 제거·재검증 순서를 권장한다.

## 구현 범위

| 화면 상태 | 결과 |
| --- | --- |
| K01 설정 메인 | 서점의 설정 버튼에서 진입; 게스트/로그인 문구 분리 |
| K02 대화 저장 동의 | 기본 `false`, 게스트 활성화 불가, 철회 시 진행 중인 메모리 저장 차단 |
| K03 기록 목록 | 로그인 상태의 세션 메모리 기록 조회·빈 상태·오류 표시; 게스트 영구 저장 없음 |
| K04 추천 이력 | 세션 메모리 조회·빈 상태·오류 표시; 개인 책장과 분리 |
| K05 개인정보·계정 | 로그인 상태에서 삭제·로그아웃·계정 삭제 상태로 이동 |
| K06 저장 대화 상세 | 합성 기록 내용과 개별 삭제 진입 |
| K07 오디오 설정 | 기존 `AudioController`의 음악·자연음·효과음 음량, 발화음, 음소거 연결; 자동 재생 없음 |
| K08 삭제 확인 | 개별·전체 세션 메모리 기록 삭제 후 목록 갱신 |
| K09 로그아웃 확인 | 주입된 `AuthRepository`에서만 실행; 기록 저장소가 사용자 변경 이벤트에 따라 정리됨 |
| K10 계정 삭제 확인 | 실제 서버 삭제 미구현 안내, 실행 버튼 없음 |
| K11 계정 삭제 완료 | 서버 삭제 성공 경로가 없어 앱에 노출하지 않음; 거짓 성공 방지 테스트 통과 |
| K12 앱 정보·출처 | 개발 빌드 안내 및 Flutter 라이선스 화면; 최종 출처·앱 버전 표시는 미완료 |
| K13 약관·개인정보처리방침 | 미확정 상태를 명시; 예시 문구를 확정 법적 문서로 표시하지 않음 |

`SettingsPage`는 하나의 `/settings` Route에서 화면 상태를 전환한다. 앱 서비스가 오디오, 추천 이력, 대화 기록 인스턴스를 소유한다. 독립 화면 Route 13개를 추가하지 않았다.

추천 제안은 UUID 요청 ID, 도서 ID, 카탈로그 버전, 시각, 수락/거절만 기록한다. 감정 원문·거절 이유·개인화 추천 문구는 저장하지 않는다. 기록 전 카탈로그 버전과 공개 도서 여부를 확인하고 조회 시 검수되지 않았거나 비활성인 도서를 숨긴다. 수락은 책장에 자동 저장하지 않는다. 합성 추천 도서의 기록 카드에는 현재 도서 메타데이터만 표시하며 실제 제품 카탈로그 책 카드로 잘못 연결하지 않는다. 사용자 ID가 바뀌면 기록과 동의가 초기화되고 진행 중인 비동기 저장·조회 결과는 거부한다.

**변경 파일:** `lib/app/{app_services,guest_journey_page,pogeunmungo_app}.dart`, `lib/features/librarian/data/memory_conversation_records.dart`, `lib/features/recommendation/data/{debug_catalog,memory_recommendation_history}.dart`, `lib/features/recommendation/presentation/recommendation_page.dart`, `lib/features/settings/presentation/settings_page.dart`, `test/features/settings/settings_foundation_test.dart` 및 이 보고서. 새 패키지·DB 마이그레이션·운영 서버 변경·에셋 수정은 없다.

## 검증 근거

| 검사 | 실제 결과 |
| --- | --- |
| `dart format` | 변경 Dart 파일 포맷 적용 |
| `flutter analyze --no-pub` | 0 issues |
| `flutter test --no-pub --reporter expanded` | **700 passed, 1 skipped**. 기존 기준 686 passed·1 skipped 유지; skip은 로컬 Supabase URL/key 미설정 Auth 통합 테스트 |
| 신규 설정·개인정보 테스트 | 8 passed: 기본 동의, 게스트 차단, 철회 경합, 개별·전체 삭제, 사용자 전환 격리, 추천 응답·버전, 오디오 상태, 화면 이동·카드 복귀·거짓 계정 삭제 방지 |
| `flutter build ios --simulator --debug --no-pub` | PASS, `Runner.app` 생성 |
| iPhone 17 Pro 시뮬레이터 | boot/install/launch PASS, 첫 입장 화면 스크린샷 `/private/tmp/domain_a_03_launch.png` 확인 |
| 시뮬레이터 설정 화면 직접 탭·캡처 | **NOT RUN**. GUI Simulator 앱을 열 수 없어 화면별 직접 조작은 위젯 테스트로만 검증 |
| `git diff --cached --check`, 변경 범위·민감 문자열 검사 | PASS, 변경 범위는 Domain A 및 공통 앱 연결·테스트·문서에 한정 |
| 실제 Supabase RLS/JWT/Keychain/DB 삭제 | **NOT RUN**. 이번 단계는 메모리 저장소만 구현 |

## 보안 차단 요소와 팀 리뷰

- 기본 앱에서 실제 Auth 주입·Keychain 저장은 아직 연결되지 않아 로그인 진입은 기존 준비 화면이다. 로그인 설정의 동작은 주입된 합성 AuthRepository로 검증했다.
- JWT 로그아웃 후 잔여 효력, 실제 세션 유효성, RLS/GRANT, 동의 철회와 서버 저장 경합, 대화 원자 저장, 계정 삭제와 백업 보존은 미검증이다. 실제 개인정보 서버 쓰기와 출시를 차단한다.
- `MemoryConversationRecords`는 현재 앱 세션의 합성 데이터만 처리한다. 철회 전 저장된 기록의 자동 삭제 정책은 미확정이며 별도 팀 합의가 필요하다. UI에서 개별·전체 삭제는 가능하다.
- 추천 종료로 일반 비활성화된 도서와 권리·안전 철회 도서를 구분하는 DB 필드가 없어, 이력 화면에서는 안전하게 모든 비활성 도서를 숨긴다. 세부 정책은 공통 Book·DB 계약 리뷰가 필요하다.
- 음량·음소거는 앱 세션에만 유지된다. 사용자별 영속 설정과 앱 재시작 복원은 실제 개인정보·세션 저장 게이트 이후 구현한다.
- K12 출처·라이선스 및 K13 법적 문서는 권리·법무 확정 전 최종 화면으로 취급하지 않는다. K01~K11의 시각적 최종 QA는 승인 화면 이미지가 제공된 뒤 필요하다.
- PR #20/#21의 원 작성자와 공통 앱 연결 변경을 함께 리뷰해야 한다. #21의 원 PR 충돌을 우회해 병합하지 않는다.

## 다음 작업

1. 팀원과 #20/#21 충돌·중복 반영 순서를 합의하고 Draft PR을 리뷰한다.
2. Keychain, JWT, RLS, 동의 경합 및 실제 삭제 게이트를 통과한 뒤 로그인·대화 저장의 서버 구현을 별도 PR로 진행한다.
3. K 화면 최종 이미지와 권리 확인된 출처·법적 문서로 시각·콘텐츠 QA를 진행하고 실기기에서 세션·오디오·접근성을 검증한다.
