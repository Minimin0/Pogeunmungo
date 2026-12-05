# Domain A Development 05 — Production Authentication & Secure Session Integration

## 판정

**조건부 구현 완료, 출시 보안 게이트 미통과.** 기존 인증 Repository와 입장 화면을 실제 앱 라우트에 연결하고, iOS Keychain 저장소를 `supabase_flutter 2.18.3`의 세션 및 PKCE 저장소로 주입했다. 게스트 흐름과 메모리 기반 개인정보 격리를 유지했다. 로컬 Auth 및 기존 DB 보안 회귀는 통과했지만, Keychain의 실제 저장·복원과 인증 화면 직접 조작을 실기기에서 검증하지 않았다. 실제 대화 기록·추천 이력·계정 삭제의 서버 저장은 계속 비활성이다.

- 기준: `origin/develop` `0519f6ad6404c38fd2887e0a7126abc9dc83dd76`.
- 브랜치: `feature/domain-a-auth-session-security`, 격리 worktree `/private/tmp/pogeunmungo-domain-a-05`.
- 구현 커밋: `6765b265af716b424b2f0f8f9180afc3bccb5603`.
- 검토용 [Draft PR #28](https://github.com/Minimin0/Pogeunmungo/pull/28). 원격 병합 없음.
- 원래 작업 트리 `/Users/choimin/Desktop/Pogeunmungo`의 미커밋 아트는 변경하지 않았다.

## 기준과 선행 PR

[제품 명세](../PRODUCT_SPEC_V2.md), [도메인 계약](DOMAIN_CONTRACTS.md), [DB 계약](DATABASE_CONTRACT.md), [보안 계약](SECURITY_CONTRACT.md), [팀 가이드](TEAM_DEVELOPMENT_GUIDE.md), [Domain A 03](DOMAIN_A_DEVELOPMENT_03_REPORT.md), [Domain A 04](DOMAIN_A_DEVELOPMENT_04_REPORT.md)를 확인했다. Team Handoff V2 디자인과 기존 에셋은 변경하지 않았다.

| PR | 최신 확인 상태 | 이 작업의 처리 |
| --- | --- | --- |
| #20 디자인 색상 토큰 | MERGED | 기존 코드 재사용 |
| #21 `AppRoutes.settings` | OPEN / CONFLICTING | 동일 라우트가 #26 병합본에 이미 있으므로 중복 구현 없음. 별도 팀 정리 필요 |
| #26 설정·기록 기반 | MERGED | `AppServices`, 설정 인증 상태 재사용 |
| #27 Domain A DB 보안 | MERGED | SQL·RLS·보안 테스트 보존, 마이그레이션 추가 없음 |

## 구현

| 영역 | 변경 내용과 경계 |
| --- | --- |
| iOS 세션 저장 | `KeychainSessionStorage`와 `KeychainPkceStorage`를 SDK의 `localStorage`·`pkceAsyncStorage`에 주입. URL authority별 계정 분리. native Security.framework generic password 사용, `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` 적용 |
| 기존 평문 세션 | SDK 2.18.3의 기본 SharedPreferences 키와 PKCE verifier 키를 iOS UserDefaults에서 제거. 기존 세션은 자동 신뢰·마이그레이션하지 않고 재로그인 요구. Keychain 실패 시 평문 저장소로 후퇴하지 않음 |
| 환경 분리 | iOS에서 URL·publishable key를 `--dart-define`으로 명시했을 때만 Supabase 초기화. HTTPS 또는 로컬 loopback HTTP 허용. `sb_publishable_`만 수용하며 `service_role`을 앱에 포함하지 않음. 이번 실행은 `127.0.0.1:55521` 격리 스택만 사용 |
| 인증 흐름 | 기존 `SupabaseAuthRepository`/`AuthSnapshot` 및 이메일·비밀번호 UI를 `/auth`에 연결. 로그인 성공 시 이전 입장/여정으로 복귀. 게스트 입장 유지, 인증 오류 문구에 서버 예외·토큰 노출 금지 |
| 사용자 전환 | 인증 변경 스트림을 메모리 책장, 대화·동의, 추천 기록에 연결. 기존 저장소의 사용자 변경 시 삭제·늦은 응답 무효화 로직 재사용. 서버 기록 Repository는 연결하지 않음 |
| 복원 실패 | 저장된 세션을 삭제하고 게스트 앱으로 안전하게 진입. 인증 재시도에는 앱 재실행이 필요할 수 있어 출시 UX 개선 대상 |

변경 파일: `ios/Runner/AppDelegate.swift`, `lib/app/{app_services,bootstrap,pogeunmungo_app}.dart`, `lib/features/auth/data/keychain_session_storage.dart`, `lib/features/auth/presentation/auth_page.dart`, `lib/main.dart`, `test/app/auth_session_wiring_test.dart`, `test/features/auth/keychain_session_storage_test.dart`, 이 보고서. 패키지·SDK·제품 DB·아트 변경 없음.

저장소 선정 근거: 설치된 SDK 소스의 기본 `SharedPreferencesLocalStorage`와 별도 PKCE SharedPreferences 기본값을 확인했다. [Apple Keychain 접근성](https://developer.apple.com/documentation/security/restricting-keychain-item-accessibility)과 [Flutter 플랫폼 채널](https://docs.flutter.dev/platform-integration/platform-channels)을 사용하므로 외부 패키지를 추가하지 않았다. [Supabase 세션](https://supabase.com/docs/guides/auth/sessions) 및 [로그아웃](https://supabase.com/docs/guides/auth/signout) 문서에 따라 JWT 잔여 효력을 별도 보안 게이트로 유지한다.

## 실제 검증

| 검사 | 결과 | 근거 / 한계 |
| --- | --- | --- |
| `dart format`, `flutter analyze --no-pub` | PASS | 0 issues |
| `flutter test --no-pub --reporter expanded` | **703 PASS, 1 SKIP** | 기존 700 PASS/1 SKIP 기준 유지, Keychain mock 1·앱 인증/전환 2 추가. SKIP은 기본 실행에서 로컬 Auth URL/key 미설정 |
| 기존 Auth 통합 테스트 | **1 PASS** | POGEUNMUNGO 전용 로컬 POC Auth URL `127.0.0.1:55321`로 합성 사용자 가입·복원·로그아웃·재로그인 실행. 테스트 계정은 실제 사용자 정보가 아님 |
| 프로젝트 전용 DB 재현 | PASS | 별도 `pogeunmungo-domain-a-05` 스택 `55521/55522`, `supabase db reset --no-seed` 성공. `supabase/config.jsonc` 임시 변경 후 원복; 격리 스택만 백업 후 중지 |
| `supabase test db` | **33 PASS** | 기존 POC 18 + 제품 테이블 15 |
| 직접 Auth/Data API | **71 PASS** | 기존 Domain A 04 스크립트를 격리 스택 포트에 맞춰 임시 복사 실행. A/B·anon·동의 경합·저장 원자성·중복·삭제·로그아웃 뒤 이전 JWT의 개인 테이블 접근 거부 포함 |
| `flutter build ios --simulator --debug --no-pub` | PASS | 로컬 URL과 로컬 publishable key를 넣은 최종 코드 빌드 |
| iPhone 17 Pro 시뮬레이터 설치·실행 | PASS (기본 입장 화면) | `simctl install/launch/screenshot`. 인증 화면 직접 조작·Keychain native 저장·재시작 복원은 미검증 |
| `git diff --check`, 민감정보·의존성 검사 | PASS | 새 의존성·비밀 키·토큰 커밋 없음; 기존 테스트 삭제 없음 |
| iPhone 실기기 Keychain, 실제 세션 갱신·자연 만료, 앱 재시작 Keychain 복원, 화면 로그인·로그아웃 E2E | **NOT RUN** | 위젯/모의 채널 및 로컬 Auth API 테스트가 이를 대체하지 않음 |

실행 로그: `/private/tmp/pogeunmungo_domain_a_05_flutter_final.log`, `pogeunmungo_domain_a_05_ios_build.log`, `pogeunmungo_domain_a_05_db_reset.log`, `pogeunmungo_domain_a_05_pgtap.log`, `pogeunmungo_domain_a_05_api_test.log`. 로그나 앱 코드에 인증 토큰을 출력하지 않았다.

## 보안 판단과 후속 게이트

1. **로그아웃 JWT:** 기존 access JWT는 만료 전 재사용될 수 있다. Domain A 04의 세 개인 테이블은 `private.active_session()`으로 로그아웃 후 읽기·쓰기를 막는 것을 71 API 검사에서 확인했다. 기존 POC 및 향후 Domain B 개인 테이블에는 자동 적용되지 않는다. 모든 제품 개인 테이블의 직접 Data API 읽기·쓰기 재검증 전 서버 개인정보 저장을 열지 않는다.
2. **Keychain:** Dart 플랫폼 채널 계약과 iOS 컴파일은 통과했지만 실제 기기 Keychain 접근성, 앱 강제 종료 후 복원, refresh, 로그아웃 삭제, 기기 잠금·OS 재설치 동작은 **NOT RUN**. 실기기 통과 전 제품 인증 완료로 판정하지 않는다.
3. **인증 복구:** 세션 복원 실패는 안전하게 게스트로 돌아가며 저장 세션을 제거한다. 그 실행에서 즉시 재로그인 가능한 화면까지 검증하지 못했다. 네트워크 오류와 Keychain 오류를 구분하는 회복 UX가 필요하다.
4. **실제 서버 기록:** 서버 대화 원문·추천 이력·실제 계정 삭제는 OFF. Domain B `books` 제품 스키마, 추천 이력 FK, Keychain 실기기, 전체 RLS 및 개인정보 삭제·백업 정책이 선행되어야 한다. K11 계정 삭제 성공을 가짜 결과로 표시하지 않는다.
5. **협업:** #21의 OPEN/CONFLICTING 상태는 상대 담당자와 정리한다. 이 PR은 #20/#26/#27 병합 후 develop 기준이며 #21 브랜치를 수정하지 않았다. 최민/노대영 리뷰 후 병합한다.

실기기 최초 검증 순서: 로컬 또는 승인된 스테이징 Auth로 로그인 → 앱 종료/재실행 복원 → 토큰 갱신·만료 → 로그아웃 Keychain 제거 → A/B 계정 전환·캐시 확인 → 잠금 상태와 재기동 → 이전 JWT 직접 API 거부. 운영 데이터·실제 개인정보는 이 게이트 전 사용하지 않는다.
