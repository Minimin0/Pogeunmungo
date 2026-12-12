# Phase 1-C2 — Supabase Backend, Authentication & Security POC

## 1. Executive Summary

**판정: Conditional Go.** 포근문고 전용 로컬 Supabase에서 Auth, 최소 데이터 스키마, RLS, 직접 Data API 요청 및 iOS 시뮬레이터 Flutter 연동을 검증했다. 기본 앱은 인증 없이 실행된다. 이 결과는 로컬 POC에 한정되며 제품의 데이터 계약, 이메일 확인 정책, 삭제 보장 또는 Supabase 최종 채택을 확정하지 않는다.

## 2. Phase 1-C1 체크포인트

브랜치 `feature/foundation`에서 Phase 1-C1의 9개 파일 출처와 staged diff, 비밀 정보, 산출물을 확인했다. `dart format` 검사, `flutter analyze`, 기존 14개 `flutter test`, `git diff --cached --check`가 통과한 후 **`27878da2ba6cc7bdec5acce5c5d33446a62c4f8f`** (`feat: validate space interaction and recommendation POCs`) 로컬 커밋을 생성했다. 원격 push/merge 및 추가 커밋은 하지 않았다. Foundation 체크포인트 `48e4fff885b8796f8447b666ef77b4b3e74fe1e1`은 유지된다.

Phase 1-C1의 실기기 60FPS, 백그라운드 입력 초기화, 화면 비율별 좌표·충돌 일관성, 0점 추천 후보 정책 및 실제 도서 검수는 **미검증** 상태로 이월한다.

## 3. 로컬 Supabase 환경

Supabase CLI 3.4.0, Flutter 3.47.2/Dart 3.13.2, Docker Engine 29.8.2/OrbStack에서 실행했다. 현재 저장소의 `supabase/config.jsonc`는 `project_id=pogeunmungo-local`, API `127.0.0.1:55321`, DB `127.0.0.1:55322`를 사용한다. Auth, PostgreSQL, PostgREST, 게이트웨이만 실행하고 나머지 서비스는 제외했다. 기존 `focus-farm-local`의 5432x 컨테이너는 계속 실행 중이었으며 변경·삭제하지 않았다. 원격 프로젝트 연결·생성·배포는 수행하지 않았다.

CLI 설정의 로컬 이메일 확인 생략과 테스트 계정은 POC 전용이다. 설정 파일과 임시 Flutter 설정에는 관리자 키를 넣지 않았다. `supabase status`의 전체 출력은 보고서에 기록하지 않았다.

## 4. Auth 구현 및 검증

실제 로컬 Auth API에서 `example.invalid` 가상 사용자 A/B 가입과 세션 발급, 잘못된 비밀번호 거부, refresh token 갱신, 유효하지 않은 JWT 거부, 로그아웃 및 로그아웃한 refresh token 거부, B 계정 전환을 확인했다. 로그인하지 않은 기본 앱은 Supabase 익명 계정을 만들지 않는다. Flutter POC는 별도 진입점에서 임시 가상 계정 가입, 본인 동의 행 조회, 로그아웃을 수행하고 시뮬레이터 화면에 PASS를 표시했다.

로그아웃 뒤 **이미 발급된 access JWT가 만료 전까지 서버에서 사용 가능한지**는 별도 검증 및 제품 정책이 필요하다. refresh token 거부만으로 즉시 JWT 폐기를 주장하지 않는다.

## 5. 검증용 데이터베이스 구조 및 ERD

마이그레이션 `supabase/migrations/20261129163206_poc_auth_rls.sql`에 5개 POC 테이블을 만들었다. PK, 사용자 FK, `NOT NULL`, 메시지/도서 ID 길이 `CHECK`, 책장 복합 PK, `(conversation_id,user_id)` 복합 FK, 대화 삭제 시 메시지 cascade, 사용자 삭제 시 관련 행 cascade, 소유자/부모 조회 인덱스를 설정했다. 가상 도서 ID만 사용하며 실제 카탈로그/DB 계약은 아니다.

```mermaid
erDiagram
  auth_users ||--o| poc_consent : owns
  auth_users ||--o{ poc_conversations : owns
  poc_conversations ||--o{ poc_messages : cascades
  auth_users ||--o{ poc_recommendations : owns
  auth_users ||--o{ poc_bookshelf : owns
```

대화 메시지의 `user_id`는 복합 FK로 부모 대화의 소유자와 일치해야 한다. 트리거, RPC, `SECURITY DEFINER` 함수는 만들지 않았다.

## 6. 테이블별 권한 및 RLS

모든 POC 테이블에 RLS를 활성화하고 `anon`의 테이블 권한을 회수했다. `authenticated`에는 필요한 CRUD SQL GRANT를 부여하되, 각 동작의 RLS를 별도로 작성했다. 모든 소유권 검사는 `auth.uid() = user_id`를 사용한다. `UPDATE`에는 `USING`과 `WITH CHECK`를 모두 적용한다. 사용자 수정 가능 JWT metadata는 사용하지 않는다.

| 테이블 | SELECT | INSERT | UPDATE | DELETE | 추가 제약 |
| --- | --- | --- | --- | --- | --- |
| `poc_consent` | 본인 | 본인 | 본인 → 본인 | 본인 | 저장 동의 flag |
| `poc_conversations` | 본인 | 본인 + 동의 | 본인 → 본인 | 본인 | 사용자 FK, 복합 UNIQUE |
| `poc_messages` | 본인 | 본인 + 동의 | 본인 → 본인 + 동의 | 본인 | 부모·자식 소유자 일치, cascade |
| `poc_recommendations` | 본인 | 본인 | 본인 → 본인 | 본인 | 가상 도서 ID |
| `poc_bookshelf` | 본인 | 본인 | 본인 → 본인 | 본인 | `(user_id,book_id)` PK |

동의 철회 시 새 메시지/원문 변경을 차단한다. 기존 저장 원문을 즉시 삭제할지 여부는 제품 정책으로 남긴다.

## 7. A/B/비로그인 접근 테스트 매트릭스

`tool/poc_backend_api_test.py`는 관리자 키를 사용하지 않고 **실제 Auth 세션 및 Data API**로 33개 assertion을 실행한다. 응답 코드와 실제 반환 행을 함께 확인했다.

| 주체/동작 | 기대 | 결과 |
| --- | --- | --- |
| 게스트 개인 대화 조회 | 권한 거부 | PASS |
| A 가입·로그인·동의·대화/메시지 저장·삭제 | 본인 데이터 허용 | PASS |
| B 가입·로그인·추천/책장 저장·삭제 | 본인 데이터 허용 | PASS |
| B → A 대화/메시지 조회·수정·삭제 | 0행 또는 거부 | PASS |
| A → B 추천/책장 조회 | 0행 | PASS |
| B → A 동의 조회 | B의 행만 반환 | PASS |
| B의 A `user_id` 위조 INSERT | 거부 | PASS |
| B의 A 대화에 메시지 추가 | 거부 | PASS |
| A의 대화 소유권 B로 변경 | 거부 | PASS |
| 로그아웃 후 B 로그인 | 이전 A 대화 0행 | PASS |
| 만료 토큰 | 별도 만료 시간 경과 검증 | NOT RUN |

JWT 위조/무효 형식은 거부됨을 확인했다. 실제 만료 시간 경과는 기다려 재현하지 않았다.

## 8. 개인정보 저장 및 삭제

동의 전 대화 INSERT가 거부되고 A 조회 결과가 0행임을 확인했다. 동의 후 대화와 가상 메시지를 저장했다. 대화 삭제 후 메시지가 0행이 되었고 B 데이터는 유지됐다. pgTAP에서는 동의 철회 후 새 메시지와 원문 변경도 거부한다.

계정 삭제 전체 흐름, 이미 발급된 access JWT의 잔여 효력, 운영 백업의 보존기간, DB 외 로그·캐시의 완전 삭제는 **NOT RUN/미확정**이다. 로컬 DB reset으로 실제 운영 삭제 보장을 추론하지 않는다. POC 데이터에는 실제 대화나 개인정보를 사용하지 않았다.

## 9. pgTAP 결과

`supabase test db`는 authenticated A/B 역할과 JWT subject를 전환하며 RLS/GRANT/동의/부모 소유권/cascade의 **18개 테스트를 통과**했다. 테스트 fixture는 SQL 트랜잭션에서 롤백된다. 이는 실제 Auth API 테스트와 별개다. 관리자 역할로 우회한 결과를 RLS 증거로 쓰지 않았다.

## 10. 실제 API 및 Flutter 연동

실제 Data API 33개 assertion 통과. `flutter pub get`, `flutter analyze`, `flutter test`(기존 14개), `flutter build ios --simulator`가 통과했다. `flutter run -t lib/poc/backend/main.dart -d 391C5C0B-7F29-4F7E-BAFA-A6EA9FCBECCD`에 저장소 밖 개인 임시 JSON의 로컬 URL/공개 키만 주입해 iPhone 17 Pro/iOS 26.5에서 **게스트 → 가입 → 본인 행 조회 → 로그아웃 PASS** 화면을 확인했다. 증거: `PHASE_1C2_BACKEND_POC.png`. 기본 `lib/main.dart`도 별도로 시뮬레이터에서 실행되어 기존 게스트 화면을 확인했다.

실기기에서는 `localhost`가 iPhone 자신이므로 Mac LAN 주소와 Debug 전용 HTTP 허용, 네트워크 접근 설정을 별도로 검증해야 한다. 실기기 테스트는 NOT RUN이다.

## 11. 마이그레이션 재현성

`supabase db reset`으로 포근문고 로컬 DB만 재생성하고 SQL 마이그레이션/seed를 재적용했다. 초기 재검증 중 설정 편집 실수로 `migrations.enabled=false`가 되어 reset이 마이그레이션을 건너뛰었고 pgTAP이 실패했다. 설정을 복구했고 의도치 않게 켜진 로컬 TLS도 껐다. 최종 reset 출력에서 마이그레이션 적용을, `supabase status`에서 `http://127.0.0.1:55321`을 확인했다. 최종 명령 결과는 아래 검증표가 기준이다. 이 과정에서 다른 프로젝트의 DB/볼륨은 변경하지 않았다.

## 12. 전체 변경 파일

| 파일 | 변경 |
| --- | --- |
| `pubspec.yaml`, `pubspec.lock` | `supabase_flutter` 2.18.3 고정 및 잠금 |
| `lib/poc/backend/main.dart` | 분리된 Flutter Auth/Data API POC |
| `supabase/config.jsonc`, `supabase/.gitignore` | 전용 로컬 프로젝트/포트 및 임시 파일 제외 |
| `supabase/migrations/20261129163206_poc_auth_rls.sql` | POC 스키마, GRANT, RLS |
| `supabase/seed.sql`, `supabase/tests/poc_auth_rls_test.sql` | 비영속 seed 설명, pgTAP fixture/테스트 |
| `tool/poc_backend_api_test.py` | 실제 Auth/Data API 검증 |
| `docs/engineering/SUPABASE_LOCAL_SETUP.md` | 로컬 재현 절차 |
| `docs/engineering/PHASE_1C2_BACKEND_POC.png` | 시뮬레이터 POC 화면 |
| `docs/engineering/PHASE_1C2_BACKEND_POC_REPORT.md` | 이 보고서 |

기존 앱 소스와 Phase 0~1-C1 문서는 변경하지 않았다. 빌드 산출물은 Git에 추가하지 않았다.

## 13. 패키지 및 버전

`supabase_flutter: 2.18.3`을 정확한 버전으로 고정했다. pub.dev의 안정 버전이며 Dart 최소 3.9, iOS 지원, MIT 라이선스를 확인했다. Flutter 3.47.2/Dart 3.13.2에서 해결되어 61개 전이 의존성이 lockfile에 추가되었다. iOS 관련 `app_links`, `shared_preferences`, `url_launcher` 전이 플러그인은 실제 시뮬레이터 빌드로 기본 호환성을 확인했다. 패키지의 보안 공지는 검색했으나 모든 전이 의존성의 취약점 부재를 보장하지 않는다. [pub.dev 패키지 정보](https://pub.dev/packages/supabase_flutter/versions/2.18.3), [설치/라이선스/의존성](https://pub.dev/packages/supabase_flutter/install).

## 14. PASS / FAIL / NOT RUN 검증 목록

| 검증 | 결과 | 근거 |
| --- | --- | --- |
| CLI/Docker/포트 분리 | PASS | CLI 3.4.0, 포근문고 5532x 및 기존 5432x 동시 확인 |
| 로컬 스택·Auth·PostgreSQL·Data API | PASS | 4개 포근문고 컨테이너 및 실제 API 요청 |
| 마이그레이션 reset 재현 | PASS | 최종 reset 적용 후 pgTAP/API 재실행 |
| pgTAP | PASS | 18개 |
| 실제 Auth/Data API | PASS | 33개 assertion |
| `supabase db lint` / `supabase db advisors` | PASS | 로컬 검사 문제 0건 |
| `flutter pub get` / Dart format | PASS | 2.18.3 lock, 형식 검사 |
| `flutter analyze` / `flutter test` | PASS | issue 0건, 기존 14개 |
| `flutter build ios --simulator` | PASS | Runner.app 생성 |
| Flutter POC / 기본 앱 시뮬레이터 | PASS | 실제 화면 및 스크린샷 확인 |
| `git diff --check` / 신규 파일·비밀 정보 검사 | PASS | 최종 검사 |
| iPhone 실기기 연결 / 운영 백업 완전 삭제 | NOT RUN | 이번 로컬 POC 범위 밖 |
| 실제 JWT 만료 시간 경과 / 계정 삭제 전체 | NOT RUN | 별도 정책·검증 필요 |

## 15. 보안상 남은 위험

- `supabase_flutter`의 기본 세션 지속 저장소(`shared_preferences`)에 대한 iOS 저장 시 암호화, 로그아웃 직후 기존 access JWT 효력, 계정 삭제 후 토큰 처리, 로그·캐시 잔존은 제품 배포 전 검증이 필요하다.
- 동의 철회 시 이미 저장된 대화 원문을 자동 삭제할지 사용자 선택을 제공할지 확정되지 않았다. 이번 POC는 철회 후 신규 저장/원문 변경을 차단한다.
- 이메일 확인을 생략한 로컬 Auth 정책, rate limit, 남용 방지, 실제 개인정보 삭제/백업 보존은 운영 환경에서 다시 설계·검증해야 한다.
- Flutter POC의 로컬 HTTP 및 공개 키는 디버그 시뮬레이터 전용이다. service role/admin 키는 앱 코드·보고서에 넣지 않았다.

## 16. Supabase 최종 채택 권장 여부

**조건부 권장.** 로컬 Auth, PostgreSQL 제약/RLS, Flutter 클라이언트 연동을 POC 수준에서 실제로 검증했고 2인 팀의 서버 운영 부담을 줄일 수 있다. 대안은 자체 API/PostgreSQL이지만 인증·권한·운영 구현 범위가 커진다. 최종 채택은 Phase 1-D 데이터 계약, 동의/철회/삭제 정책, 계정 삭제 및 실기기/운영 보안 검증 후 결정한다. [Supabase RLS 공식 문서](https://supabase.com/docs/guides/database/postgres/row-level-security), [pgTAP 정책 테스트](https://supabase.com/docs/guides/database/postgres/testing-row-level-security).

## 17. Phase 1-C3 Go / No-Go

**Conditional Go.** 다음 독립 POC 착수는 가능하다. 이 DB 스키마나 인증/저장 정책을 제품 계약으로 승격하는 것은 보류한다. Phase 1-D 전까지 사용자 데이터 계약, 동의 철회 시 기존 기록 처리, 계정 삭제/잔여 세션, iOS 실기기 네트워크/보안 저장소, 실제 카탈로그 연결을 결정·검증해야 한다.
