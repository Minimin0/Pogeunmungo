# Domain A Development 04 — Supabase Product Backend & Security Foundation

## 판정

**조건부 구현 완료.** 제품용 `user_preferences`, `conversations`, `conversation_messages` 마이그레이션과 원자 저장 RPC를 작성하고 프로젝트 전용 격리 로컬 Supabase에서 재현·검증했다. 실제 Flutter 앱의 서버 저장은 활성화하지 않았다. `books` 제품 마이그레이션이 아직 없어 `recommendation_history`는 생성하지 않았다. 운영 Supabase에는 접근하지 않았다.

- 기준: `origin/develop` `c3242ed827800bf7804d207012291abcdb69f7b2`; 독립 worktree `/private/tmp/pogeunmungo-domain-a-04`, 브랜치 `feature/domain-a-backend-security`.
- SQL·보안 테스트 구현 커밋: `5573aba` (`feat: add consent-guarded Domain A product tables`).
- 검토용 [Draft PR #27](https://github.com/Minimin0/Pogeunmungo/pull/27)을 `develop` 대상으로 생성했다. 원격 병합은 하지 않았다.
- 미병합 PR: [#20](https://github.com/Minimin0/Pogeunmungo/pull/20) OPEN, [#21](https://github.com/Minimin0/Pogeunmungo/pull/21) OPEN/CONFLICTING, [#26](https://github.com/Minimin0/Pogeunmungo/pull/26) OPEN/Draft. #26을 **로컬에서만** 병합한 통합 브랜치 위에 작성했다. 팀원 원본 브랜치·기존 미커밋 아트는 보존했다.
- 기준 문서: `AGENTS.md`, [제품 명세](../PRODUCT_SPEC_V2.md), [도메인](DOMAIN_CONTRACTS.md), [DB](DATABASE_CONTRACT.md), [보안](SECURITY_CONTRACT.md), [팀 협업](TEAM_DEVELOPMENT_GUIDE.md), [Domain A 03](DOMAIN_A_DEVELOPMENT_03_REPORT.md). Team Handoff V2 ZIP 무결성 통과, V3 Registry 84개 중 K01~K13 확인.
- 설치된 CLI `3.4.0`의 `--help`로 migration/reset/test/lint/advisors 명령을 확인했다. [Supabase 변경 기록](https://supabase.com/changelog.md), [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security.md), [Data API 권한](https://supabase.com/docs/guides/api/securing-your-api.md), [세션](https://supabase.com/docs/guides/auth/sessions.md), [로그아웃](https://supabase.com/docs/guides/auth/signout.md) 최신 공식 문서를 확인했다. CLI·SDK 업그레이드는 하지 않았다.

## 구현한 DB 계약

마이그레이션: [`20261203105317_domain_a_preferences_conversations.sql`](../../supabase/migrations/20261203105317_domain_a_preferences_conversations.sql). 기존 POC 마이그레이션을 수정하지 않았다.

| 객체 | 주요 계약 |
| --- | --- |
| `user_preferences` | 사용자 UUID PK/FK CASCADE, 음악·자연음·효과음 볼륨 0..1, 발화음 설정, 저장 동의 기본 `false`, 갱신 시각. INSERT 시 `save_conversations=false` 강제 |
| `conversations` | UUID PK, 사용자 FK CASCADE, 생성·저장 시각, 소유자/저장 시각 인덱스 |
| `conversation_messages` | UUID PK, `(conversation_id,user_id)` 복합 FK CASCADE, 순번 UNIQUE·양수, 역할 `user|librarian`, 공백 제외 1..2000자, 부모·순번 인덱스 |
| `private.active_session()` | 서명된 JWT의 `session_id`가 현재 `auth.sessions`에 존재하고 같은 사용자이며 유효한지 확인. `SECURITY DEFINER`, 빈 search path, `authenticated`만 실행 가능 |
| `public.save_conversation(uuid,jsonb)` | 로그인·유효 세션·동의 확인, 동의 행 `FOR UPDATE` 잠금, 1..50개 메시지 검증, 부모와 자식 전체를 한 트랜잭션으로 저장. 요청 UUID 재시도는 기존 행을 반환하고 원문을 바꾸지 않음 |

세 개인 테이블 모두 RLS를 활성화하고 `anon` 테이블 권한을 제거했다. `authenticated`에는 preferences `SELECT/INSERT/설정 컬럼 UPDATE`, conversations `SELECT/DELETE`, messages `SELECT`만 부여했다. 대화·메시지 직접 INSERT/UPDATE는 불가하며 저장은 동의 잠금 RPC만 가능하다. 모든 개인 읽기·쓰기 정책은 소유권과 `private.active_session()`을 함께 검사한다. `user_id`, 원문 등 불변 필드는 업데이트 권한이 없다. RPC는 감정 원문·추천 이유·인증 토큰을 별도 컬럼이나 로그에 저장하지 않는다.

**정책 미확정:** 철회 이전 대화는 자동 삭제하지 않는다. 사용자는 개별·전체 삭제가 가능하나, 철회 시 기존 기록의 보존/즉시 삭제, 백업·로그 삭제 기한은 팀 합의 전 확정하지 않는다. 동일 요청 UUID로 다른 내용을 재전송하면 기존 저장 내용을 그대로 반환하는 멱등성을 선택했다. 재시도 내용 불일치의 별도 오류화 여부는 팀 리뷰 대상이다.

## 격리 환경과 검증

기존 `pogeunmungo-local`(5532x) 및 다른 프로젝트 컨테이너와 분리하기 위해 **테스트 중에만** worktree의 `supabase/config.jsonc`를 `pogeunmungo-domain-a-04`/5542x로 바꾸고 별도 Docker 스택을 시작했다. 테스트 후 이 스택만 백업 후 중지하고 config 원본을 복원했다. 테스트 계정은 `example.invalid` 합성 주소를 사용하고 모두 삭제했다. 기존 스택 및 Docker 볼륨을 변경하지 않았다. 로컬 project link는 `null`이었다.

| 검사 | 결과 |
| --- | --- |
| `supabase db reset --no-seed` | PASS, POC 마이그레이션 다음에 신규 제품 마이그레이션 순서대로 재적용 |
| `supabase test db` | **33 PASS** = 기존 POC 18 + 신규 제품 스키마/권한 15 |
| `python3 tool/domain_a_04_api_test.py` | **71 PASS**. A/B 양방향 소유권, anon, 직접 Data API 우회, 기본 미동의, 원자 저장·중복 요청, 거절된 배치의 DB 무변경, 행 잠금 동의 경합, 개별·전체 삭제, 자식 cascade, JWT, 계정 삭제 확인 |
| 로그아웃 뒤 이전 access JWT | JWT 자체는 만료 전이지만 신규 개인 테이블 SELECT 결과 `[]`, UPDATE 실제 DB 변경 0, 저장 RPC 거부. 인증 refresh token도 거부. 유효한 개인 행이 DB에 남아 있는 상태에서 확인 |
| `supabase db lint --schema public --fail-on warning` | PASS, 0건 |
| `supabase db advisors --type security --level warn --fail-on warn` | PASS, 0건 |
| `flutter analyze --no-pub` | PASS, 0 issues |
| `flutter test --no-pub --reporter expanded` | **700 PASS, 1 skip**. 기존 700/1 기준 유지. Skip은 로컬 Auth 통합 테스트의 환경 변수 미설정 |
| iPhone Keychain 실기기, JWT 실제 1시간 자연 만료, Flutter↔신규 제품 API E2E | **NOT RUN** |

실행 로그는 `/private/tmp/domain_a_04_reset_final.log`, `domain_a_04_pgtap_final.log`, `domain_a_04_api_final.log`, `domain_a_04_lint.log`, `domain_a_04_advisor.log`, `domain_a_04_flutter.log`에 있다. 로그에 토큰이나 대화 원문을 출력하지 않았다. 테스트 스크립트의 지역·포트 assertion은 다른 프로젝트를 잘못 겨냥하면 실행을 중단한다.

## 세션·클라이언트 경계

설치된 `supabase_flutter 2.18.3` 소스에서 `persistSession=true` 기본값일 때 세션 JSON이 `SharedPreferencesLocalStorage`에 기록되는 것을 재확인했다. 이는 Keychain 검증을 대신하지 않는다. 제품 앱은 현재 Supabase를 초기화하거나 신규 DB Repository를 주입하지 않는다. 기존 `SupabaseAuthRepository`는 유지했다. iOS Keychain 기반 `LocalStorage` 구현/패키지 선정, 기존 저장 세션 마이그레이션·삭제, 앱 재시작·계정 전환·늦은 응답 차단은 실기기 검증 후 별도 변경이다. 현재 앱의 서버 저장은 **OFF**다.

Supabase 공식 문서대로 일반 access JWT는 로그아웃 뒤 `exp`까지 유효할 수 있다. 이번 마이그레이션의 RLS는 `auth.sessions` 확인으로 신규 개인 테이블에서 잔여 접근을 막았지만, 기존 POC 테이블과 향후 Domain B 테이블에는 이 보호가 자동 적용되지 않는다. 새 개인 테이블마다 동일한 읽기·쓰기 게이트와 직접 API 검증이 필요하다.

## 차단 요소와 협업 순서

1. Domain B 제품 `books` ID·catalogVersion·검수/활성 상태 마이그레이션이 없어 추천 이력 FK, 서버 버전 검증 및 추천 이력 CRUD는 **BLOCKED**. 임시 도서 테이블을 만들지 않았다. Domain B 담당자의 스키마 PR 리뷰 후 단일 작성자 순서로 후속 마이그레이션을 작성한다. 개인 책장 스키마도 중복 구현하지 않았다.
2. #20/#21/#26의 병합·충돌 및 공통 앱 주입 계약이 정리되기 전 Flutter 설정 UI를 신규 서버 Repository로 전환하지 않는다. 이 PR은 선행 PR과 중복 diff를 포함하는 Draft 의존 PR이다.
3. 실제 개인정보 저장·출시는 Keychain 실기기, 클라이언트의 동의 전 원문 전송 차단, 사용자 전환 캐시/비동기 응답 무효화, 전체 개인 테이블 JWT 세션 검사, 백업·로그 정책, 계정 삭제의 권한 있는 서버 흐름을 검증해야 한다. 이 작업의 DB/API 검증만으로 완료 처리하지 않는다.
4. 기존 `supabase/migrations/`에는 POC 마이그레이션이 포함된다. 이 체인을 운영 프로젝트에 그대로 적용하지 않는다. 제품 배포 마이그레이션 분리 전략은 팀과 합의한다.

**변경 파일:** 신규 SQL 마이그레이션, [`domain_a_product_security_test.sql`](../../supabase/tests/domain_a_product_security_test.sql), [`domain_a_04_api_test.py`](../../tool/domain_a_04_api_test.py), 이 보고서. 앱 기능 코드·패키지·운영 DB·팀원 브랜치는 수정하지 않았다.
