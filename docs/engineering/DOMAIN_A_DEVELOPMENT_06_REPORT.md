# Domain A Development 06 — Product Data Integration & Privacy Lifecycle

## 판정

**로컬 제품 데이터 연동 구현 완료, 운영 개인정보 저장은 차단 상태.** 기존 Domain A 04의 제품 테이블·RPC에 Flutter Repository를 연결하고 설정·대화 UI에서 실제 로컬 Data API 경로를 사용할 수 있게 했다. 인증 사용자에게도 이 경로는 명시적으로 구성한 **loopback Supabase**에서만 주입된다. 게스트와 일반 제품 URL은 기존 세션 메모리 경로를 유지한다. 실제 iPhone Keychain과 전체 제품 개인 테이블 보안 게이트가 끝나지 않아 운영 개인정보 저장 및 출시는 승인하지 않는다.

- 기준 `origin/develop`: `0519f6ad6404c38fd2887e0a7126abc9dc83dd76`.
- 선행 [Draft PR #28](https://github.com/Minimin0/Pogeunmungo/pull/28): OPEN, 이 보고서 작성 시 미병합. 구현 기반 커밋 `f126df12471deb60e91720f47ad5161bfb497666`.
- 작업 브랜치 `feature/domain-a-product-data-integration`, 격리 worktree `/private/tmp/pogeunmungo-domain-a-06`.
- 구현 커밋 `cb9be7980fb8f4a41b9fbccf7dc4d51b69bf4a21`.
- [Draft PR #29](https://github.com/Minimin0/Pogeunmungo/pull/29)은 **#28 브랜치를 base로 한 stacked PR**이다. #28 병합 후 develop로 재대상 지정하고 충돌·전체 회귀 검증이 필요하다. 원격 병합 없음.
- 원래 `/Users/choimin/Desktop/Pogeunmungo`의 미커밋 아트·팀원 브랜치는 변경하지 않았다.

## 기준 계약과 변경 범위

[제품 명세](../PRODUCT_SPEC_V2.md), [도메인](DOMAIN_CONTRACTS.md), [DB](DATABASE_CONTRACT.md), [보안](SECURITY_CONTRACT.md), [팀 가이드](TEAM_DEVELOPMENT_GUIDE.md), [Domain A 03](DOMAIN_A_DEVELOPMENT_03_REPORT.md), [04](DOMAIN_A_DEVELOPMENT_04_REPORT.md), [05](DOMAIN_A_DEVELOPMENT_05_REPORT.md)를 기준으로 했다. Team Handoff V2 에셋·디자인은 변경하지 않았다. 이번 단계에서 ZIP 자체의 새 무결성 검사는 수행하지 않았다.

| 기능 | 실제 구현과 경계 |
| --- | --- |
| 사용자 설정 | `user_preferences`의 사용자별 기본 행 생성·조회, 음악/자연음/SFX 볼륨·몽글 발화음·대화 저장 동의 수정. 서버 성공 후 오디오 상태 적용, 실패 메시지와 재시도 UI 제공. 음소거는 기존 세션 상태 유지 |
| 대화 기록 | `conversations` 목록은 메타데이터만 조회하고 사용자가 누른 기록에 한해 `conversation_messages`를 순번대로 조회. UUID 멱등 키로 `save_conversation` RPC 호출, 개별·전체 삭제는 기존 FK cascade 이용 |
| 원문 전송 게이트 | 인증 Snapshot과 SDK 현재 세션의 사용자·만료 시각 일치, 로컬에서 확인된 동의, 서버 `save_conversations=true` 재조회 후에만 원문 RPC. 철회는 로컬 게이트를 즉시 닫고 DB의 기존 동의 행 잠금 RPC가 저장/철회 순서를 결정 |
| 사서 UI | 동의가 확인된 로컬 인증 세션에서 대화 종료 후에만 **명시적 ‘이 대화 저장’** 제공. 같은 화면의 재시도는 같은 요청 UUID를 사용하고 중복 터치를 막음. 안전 안내 전환 시 메모리 대화 후보를 지우고 저장 버튼 미노출 |
| 격리·lifecycle | 모든 요청에서 현재 사용자와 SDK 세션을 비교하고 요청 전후 generation을 검사. 계정 전환·로그아웃·만료 시 동의/설정 캐시를 비우고 늦은 결과를 거부. 설정 화면은 비활성화 시 선택한 대화 상세를 숨기고 복귀 시 인증·설정을 다시 확인 |
| 인증 복구 | Keychain 오류 시 평문 저장으로 후퇴하지 않고 게스트·로그인 불가 안내. 세션 복원 일반 오류 시 저장 세션 정리 후 게스트 진입과 재로그인 화면 제공. 오류·토큰 원문을 UI에 표시하지 않음 |
| 추천 이력 | Domain B 제품 `books` 마이그레이션이 없어 서버 테이블·저장 **BLOCKED**. 기존 메모리 추천 이력과 책장 분리 유지 |

주요 파일: `lib/features/settings/data/supabase_private_data_repository.dart`, `lib/features/settings/presentation/settings_page.dart`, `lib/features/librarian/{domain/conversation_message.dart,presentation/librarian_page.dart}`, `lib/app/{app_services,bootstrap,guest_journey_page,pogeunmungo_app}.dart`, `lib/features/auth/presentation/auth_page.dart` 및 대응 테스트. 새 SQL 마이그레이션, 패키지, SDK 업데이트, 에셋 변경 없음.

## 검증 근거

| 검사 | 결과 | 범위·한계 |
| --- | --- | --- |
| `dart format`, `flutter analyze --no-pub` | PASS | 0 issues |
| 전체 `flutter test --no-pub --reporter expanded` | **708 PASS / 2 SKIP** | 05 기준 703 PASS/1 SKIP 유지. 새 SKIP 1은 로컬 Repository 환경 변수가 없는 기본 실행. 두 로컬 테스트는 아래에서 별도 실행 |
| 로컬 Auth Flutter 통합 | **1 PASS** | 기존 `55321` 포근문고 POC 스택의 합성 계정 가입·복원·로그아웃·재로그인. 생성 계정만 추적 삭제 |
| Flutter Repository ↔ 실제 로컬 Auth/Data API | **1 PASS** | 독립 `pogeunmungo-domain-a-06` 스택 `55621/55622`. A/B 설정 생성·재조회·수정, 동의 전 거부, 원자 저장·멱등 재시도, A/B 기록 격리, 동의 철회와 진행 중 저장, 개별·전체 삭제. 연결 끊긴 API의 오류 매핑과 지연된 A 응답의 B 적용 거부도 검사 |
| 동의 전 원문 HTTP 차단 | PASS (합성) | 지연 응답 HTTP 서버에서 동의 없는 저장 호출 뒤 수신 요청 0건 확인. 실제 로컬 DB에서는 원문 행 0건 확인 |
| DB migration reset·pgTAP | **33 PASS** | 04의 POC 18 + 제품 15. 제품 마이그레이션을 새로 만들거나 기존 것을 변경하지 않음 |
| 직접 Auth/Data API 보안 회귀 | **71 PASS** | A/B, anon, 직접 우회, 동의 경합, JWT 잔여 접근, 삭제 cascade. HTTP 코드뿐 아니라 행과 DB 변경 검사 |
| DB lint / security advisor | PASS | 둘 다 warning 0건 |
| iOS Simulator Debug Build·설치·실행 | PASS | 로컬 publishable key와 URL로 빌드, iPhone 17 Pro 기본 입장 화면 확인. 인증·설정 화면 직접 조작은 미실행 |
| `git diff --check`, 새 의존성·민감정보 검사 | PASS | `pubspec`·SQL·config 원본 diff 없음, 서비스 키·토큰·원문 커밋 없음 |
| 실제 iPhone Keychain, 자연 만료/갱신, 운영·스테이징 데이터, 백업 삭제 | **NOT RUN** | 로컬 합성 테스트로 대체 불가 |

실행 로그: `/private/tmp/pogeunmungo_domain_a_06_flutter_verified.log`, `pogeunmungo_domain_a_06_repo_integration_final.log`, `pogeunmungo_domain_a_06_auth_integration.log`, `pogeunmungo_domain_a_06_pgtap.log`, `pogeunmungo_domain_a_06_api.log`, `pogeunmungo_domain_a_06_ios_final.log`, `pogeunmungo_domain_a_06_db_lint.log`, `pogeunmungo_domain_a_06_advisor.log`. 테스트 계정은 `example.invalid` 합성 주소만 사용했고 삭제했다. 06 스택은 테스트 뒤 백업 후 중지했으며 기존 포근문고 POC 및 다른 프로젝트 컨테이너·볼륨은 보존했다.

## 미해결 사항과 출시 게이트

1. iPhone 실기기에서 Keychain 저장·복원·로그아웃 제거, 앱 재시작, 토큰 갱신·자연 만료, A/B 전환을 확인해야 한다. 세션 복원 실패는 모의 ViewModel/화면 경로로 검증했으며 실제 기기에서 오류를 강제한 E2E는 **NOT RUN**.
2. Domain A 개인 테이블의 로그아웃 뒤 이전 JWT 접근 거부는 로컬 API에서 확인했다. 향후 Domain B 개인 테이블을 포함한 **전체** 제품 RLS/GRANT와 직접 API 읽기·쓰기를 재검증해야 한다.
3. 동의 철회 이전 기록의 자동 삭제 여부, 백업·로그 보존 기한과 삭제 재적용 절차는 팀 정책 합의 대기다. 원격 다른 기기의 동의 변경과 원문 전송 사이의 아주 짧은 경합은 서버 RPC가 저장을 거부하지만 이미 전송된 요청 자체를 회수할 수 없으므로 출시 위험 검토가 필요하다.
4. 실제 계정 삭제와 서버 추천 이력은 비활성이다. 추천 이력은 Domain B `books` 제품 스키마와 버전·공개 정책 PR 이후 단일 작성자 마이그레이션으로 진행한다. 임시 도서 테이블을 생성하지 않았다.
5. #28이 미병합이라 #29는 독립 develop 병합 대상이 아니다. #28 리뷰·병합 후 #29 base 변경, 공통 코드 충돌 확인 및 전체 Flutter/DB/API 재검증이 필요하다.

**다음 실행:** 상대 담당자에게 #29의 Repository·화면 주입 계약과 #28 의존성을 리뷰 요청한다. 실제 개인정보 서버 저장은 실기기·전체 보안·정책 게이트가 끝날 때까지 OFF를 유지한다.
