# Phase 2-A1 인증·세션 구현 보고

**판정:** 합성 데이터 기반 A1 독립 개발 가능. 공통 계약 연결·Keychain·개인정보 보안 게이트는 미완료. 기준 `develop`/`6b86923`; 작업 `feature/auth`. 정책 확정이나 제품 DB 변경은 없다.

## 구현 및 경계

| 항목 | 파일 | 결과 |
| --- | --- | --- |
| 상태·인터페이스 | `lib/features/auth/domain/` | 게스트·인증·만료 스냅샷, 비밀값 없는 Repository 경계 |
| SDK 어댑터 | `lib/features/auth/data/supabase_auth_repository.dart` | 가입·로그인·복원·로그아웃, SDK 상태 스트림과 UTC 만료 시각 |
| UI 상태·화면 | `lib/features/auth/presentation/` | 선택적 로그인/가입, 게스트 계속, 검증, 중복 요청 방지, 오류·안내·접근성 텍스트 |
| Fake·검증 | `test/support/fake_auth_repository.dart`, `test/features/auth/` | 합성 사용자와 상태 전환·위젯·로컬 Auth 경로 |

토큰은 SDK 내부에만 둔다. ViewModel은 서버 예외 내용을 버리고 안전한 한국어 문구만 제공한다. 늦게 끝난 복원·인증 작업은 반환된 과거 스냅샷 대신 Repository의 최신 상태를 사용한다. 비밀번호 입력 컨트롤러는 성공·화면 종료 시 지운다. `lib/poc/`를 import하지 않는다.

공통 `Result<T>`/`DomainFailure` 및 라우팅은 팀원의 선행 PR이 아직 develop에 없어서 중복 구현하거나 공통 파일을 수정하지 않았다. 현재 Repository의 예외 경계와 `AuthPage` 주입 방식을 공통 PR 병합 후 맞춘다. 현재 기본 앱에서 새 화면으로 가는 경로는 **미연결**이며 실제 앱 여정 완료로 간주하지 않는다.

## 검증

| 검사 | 결과 | 근거·한계 |
| --- | --- | --- |
| `dart format` | PASS | 변경 Dart 9개 포맷 |
| `flutter analyze` | PASS | 0 issue |
| `flutter test` | PASS | 30 pass, 로컬 조건부 1 skip; Foundation 25 유지 |
| 로컬 Auth 통합 | PASS | 포근문고 전용 `127.0.0.1:55321`, linked project 없음 확인; 합성 계정 가입→복원→로그아웃→로그인→로그아웃, 계정 삭제 |
| `flutter build ios --simulator` | PASS | Runner.app 생성 |
| 실제 iPhone·Keychain | NOT RUN | 저장 방식·플러그인 합의와 실기기 필요 |
| 앱 전체 인증 경로 | NOT RUN | 공통 라우트 병합 후 연결 필요 |

로컬 직접 클라이언트는 기본 PKCE가 async storage를 요구하므로 테스트에서만 implicit Auth 흐름을 지정했다. 제품 앱의 세션 저장 선택은 이 테스트로 검증되지 않았다.

## 후속 의존성과 보안

- 공통 PR 병합 후 `Result<T>` 오류 매핑, 라우트 연결, 책장 등 사용자별 캐시·구독 정리의 통합 테스트가 필요하다.
- `supabase_flutter` 기본 세션 영속 저장을 제품에 바로 사용하지 않는다. Keychain 구현·이관·삭제는 팀 합의와 iPhone 검증이 필요하다. 그 전에는 비영속 세션과 합성 데이터로만 개발한다.
- 로그아웃 이후 이미 발급된 access JWT가 남을 수 있다. 개인 데이터 읽기·쓰기 즉시 차단 정책, 실제 만료, 계정 삭제, 제품 RLS·GRANT와 직접 Data API 검증은 [보안 계약](SECURITY_CONTRACT.md)의 미해결 게이트다.
- 실기기 로그인·로그아웃·계정 전환과 오프라인/복원 실패 검증은 후속 통합 단계에서 수행한다. 이 보고서는 실제 개인정보 서버 저장이나 출시 승인을 뜻하지 않는다.
