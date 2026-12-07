# Phase 1-D 제품 DB 계약 제안

**상태: 리뷰 방향 합의, 세부 DB/보안 계약 승인 대기, 제품 마이그레이션 미적용.** [합의 기록](FOUNDATION_REVIEW_DECISIONS.md)을 참조한다. 기준: [제품 명세 §13–15](../PRODUCT_SPEC_V2.md), [POC 마이그레이션](../../supabase/migrations/20261129163206_poc_auth_rls.sql), [도메인 계약](DOMAIN_CONTRACTS.md). POC의 `poc_*`는 제품 스키마가 아니다. 아래 테이블은 P0에 필요한 최소 집합이며 별도 RPC는 현재 제안하지 않는다.

## ERD

```mermaid
erDiagram
  auth_users ||--o| profiles : owns
  auth_users ||--o| user_preferences : owns
  auth_users ||--o{ recommendation_history : owns
  auth_users ||--o{ bookshelf_items : owns
  auth_users ||--o{ conversations : owns
  books ||--o{ recommendation_history : referenced
  books ||--o{ bookshelf_items : saved
  conversations ||--o{ conversation_messages : contains
```

## 테이블·제약

모든 시각은 `timestamptz` UTC 저장·ISO-8601 직렬화하고, 도서 출판일 `date`는 시간대 없는 `YYYY-MM-DD`로 직렬화한다. PostgreSQL `uuid`는 Dart에서 소문자 하이픈 포함 정규 문자열로 주고받는다. `?` 표기 필드만 nullable이며 나머지는 `NOT NULL`이다. UUID는 `auth.users.id` 또는 `gen_random_uuid()`와 연계한다.

| 테이블 | 컬럼과 타입 | 키·제약·인덱스 | 삭제 |
|---|---|---|---|
| `profiles` | `id uuid`, `nickname text?`, `created_at timestamptz`, `updated_at timestamptz` | PK `id`, FK `id→auth.users`; nickname 길이·공백 검증 | 사용자 삭제 시 CASCADE |
| `books` | `id uuid`, `title text`, `author text`, `publisher text?`, `published_on date?`, `isbn text?`, `genres text[]`, `themes text[]`, `keywords text[]`, `rest_goals text[]`, `reading_burden text`, `summary text`, `recommendation_reasons jsonb`, `cover_asset text?`, `review_status text`, `is_active boolean`, `catalog_version text` | PK `id`; 제목·저자·버전 공백 금지; 부담/검수상태 CHECK; `isbn` 부분 UNIQUE(값 있을 때); 검색 범위가 결정되면 인덱스 실측 | 물리 삭제 제한, 비활성화·버전 교체 우선 |
| `recommendation_history` | `id uuid`, `user_id uuid`, `book_id uuid`, `catalog_version text`, `recommended_at timestamptz`, `response text?`, `request_id uuid` | PK `id`, FK `user_id→auth.users`, `book_id→books` RESTRICT; UNIQUE `(user_id,request_id)` 재시도 멱등성; `response`는 null 또는 `accepted|declined` CHECK; `(user_id,recommended_at DESC)` | 사용자 CASCADE, 도서 RESTRICT |
| `bookshelf_items` | `user_id uuid`, `book_id uuid`, `catalog_version text`, `saved_at timestamptz` | PK `(user_id,book_id)`; FK 각각 사용자 CASCADE·도서 RESTRICT; PK가 사용자 조회 인덱스 겸용 | 사용자 CASCADE, 도서 RESTRICT |
| `conversations` | `id uuid`, `user_id uuid`, `created_at timestamptz`, `saved_at timestamptz` | PK `id`, UNIQUE `(id,user_id)`; FK 사용자 CASCADE; `(user_id,saved_at DESC)` | 사용자 CASCADE, 자식 CASCADE |
| `conversation_messages` | `id uuid`, `conversation_id uuid`, `user_id uuid`, `sequence_no integer`, `role text`, `content text`, `created_at timestamptz` | PK `id`; FK `(conversation_id,user_id)→conversations(id,user_id)` CASCADE; UNIQUE `(conversation_id,sequence_no)`; sequence>0, role `user|librarian`, content 길이 CHECK; `(conversation_id,sequence_no)` | 부모 CASCADE |
| `user_preferences` | `user_id uuid`, `music_volume real`, `nature_volume real`, `sfx_volume real`, `voice_sfx_enabled boolean`, `save_conversations boolean`, `updated_at timestamptz` | PK/FK `user_id→auth.users` CASCADE; 각 볼륨 유한·0..1 CHECK; 저장 동의 기본 false | 사용자 CASCADE |

`recommendation_history`는 한 권을 **제안한 기록**이고 `bookshelf_items`는 사용자가 직접 저장한 책이다. 제안 행은 `response=null`로 만들고 수락 시 `accepted`, 거절·재추천 시 `declined`로 **한 번만** 바꾼다. 재추천마다 새 `request_id`와 새 제안 행을 만든다. `book_id`·`user_id`·`recommended_at`·`catalog_version`은 변경하지 않는다. 승인 대안은 단일 테이블의 append-only `offered/accepted/declined` 사건 행이며, 별도 테이블 증설은 제안하지 않는다. 현재 권장안은 응답 단회 UPDATE를 허용하므로 이전 문서의 불변 이벤트 표현을 철회한다. 한쪽 삭제·추가가 다른 쪽을 자동 변경하지 않는다. 거절 이유·감정 원문·추천 이유는 이력에 저장하지 않는다.

`books.id`는 앱 JSON과 DB에 동일한 UUID를 사용한다. Repository는 `catalog_version`을 비교해 오래된 카탈로그를 사용자에게 알리지만 **서버도** 이력·책장 INSERT에서 보낸 `catalog_version`과 `books`의 현재 버전·검수/활성 상태를 동일 트랜잭션에서 확인해야 한다. 권장안은 해당 도서 행을 잠그고 검증하는 좁은 DB 트리거다. 대안은 버전별 도서 행과 복합 FK로 과거 버전 보존까지 모델링하는 방식이며, 데이터 규모·이력 표시 요구를 보고 선택한다. 단순 FK `book_id→books.id`와 앱 검사만으로는 직접 Data API 우회를 막지 못한다. 출판일과 ISBN은 nullable 유지에 합의했다. 도서 개정 시 ID 유지 규칙은 검수 후 승인한다. 로컬 JSON 단일 버전이 원본이며 서버 books는 참조·버전 검증용이다.

## GRANT와 RLS

전 개인 테이블 RLS 활성화. `anon`에는 개인 테이블 권한 없음. `authenticated`에는 필요한 SELECT/INSERT/UPDATE/DELETE만 명시한다. `books`는 `anon`·`authenticated` SELECT만, 쓰기는 검수 파이프라인의 별도 관리자 역할로 제한한다. 단순 권한 부여와 RLS를 모두 요구한다.

| 테이블 | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| `profiles` | 본인 | 본인(생성 흐름 확정 시) | 본인, `id` 유지 | 본인 또는 계정 삭제 흐름 |
| `books` | 검수·활성 도서 및 기존 책장의 일반 비활성 도서 열람 유지 방향(공개 범위·권리/안전 철회 정책 세부 승인 대기) | 일반 사용자 금지 | 일반 사용자 금지 | 일반 사용자 금지 |
| `recommendation_history` | 본인 | 본인·유효 도서/버전 | 본인 `response`만 null→`accepted|declined` 단회 | 본인(기록 삭제 UX 확정 시) |
| `bookshelf_items` | 본인 | 본인·유효 도서/버전 | 일반 사용자 금지(삭제 후 재저장) | 본인 |
| `conversations` | 본인 | 본인·동의 확인 | 일반 사용자 금지(원문 필드 없음) | 본인 |
| `conversation_messages` | 본인+부모 소유 | 본인+부모 소유+동의 확인 | 일반 사용자 금지(정정 UX 필요 시 재검토) | 부모 삭제 경로 또는 본인+부모 소유 |
| `user_preferences` | 본인 | 본인 | 본인, `user_id` 유지 | 계정 삭제 흐름 |

`USING`은 기존 행의 `auth.uid()=user_id`, `WITH CHECK`는 새 행의 동일 조건을 적용한다. `recommendation_history` INSERT는 `response IS NULL`을 강제한다. UPDATE는 컬럼 GRANT를 `response`로 한정하고, 트리거 또는 동등한 DB 강제로 기존 null→허용값의 단회 전이와 다른 컬럼 불변성을 검사해야 한다. RLS 소유권 검사만으로 이 전이를 보장할 수 없다. 메시지의 복합 FK는 A가 B 부모를 참조하는 것을 DB에서도 막는다. 동의 체크는 직접 Data API의 INSERT/UPDATE까지 적용해야 한다. 저장 요청과 철회가 동시에 들어오는 경우 단순 RLS의 MVCC 스냅샷만으로 선후관계를 보장하지 않으므로, 제품 적용 전에 **한 트랜잭션의 행 잠금 또는 동등한 직렬화 경로**를 설계·pgTAP/동시 API 테스트로 확정한다. 이에 필요한 최소 함수만 승인 후 만든다. 현재 POC의 `poc_conversations`에는 원문 필드가 없어 UPDATE 허용이 곧 원문 우회라는 주장은 성립하지 않는다.

## 보존·삭제와 검증

개별 대화 DELETE는 메시지 CASCADE, 전체 삭제는 사용자 소유 대화 전체 DELETE, 계정 삭제는 사용자 FK 데이터 CASCADE를 목표로 한다. 도서 참조는 보존을 위해 RESTRICT하고 비활성화한다. 백업·로그의 삭제 기한과 복원 시 재출현 방지는 운영 정책 승인 전 미확정이다. 서비스 키를 앱에 넣지 않으며 계정 삭제의 권한 있는 서버 경로는 별도 심사한다. 검증 기준: 새 로컬 DB에 마이그레이션 재현, 테이블별 GRANT, A/B 양방향 CRUD, 익명, 위조, 부모 FK, 동의 철회, 삭제 cascade, Data API 결과와 실제 행 변화 확인. **실증 근거:** [POC 18 pgTAP·133 API assertion](PHASE_1D_CONTRACT_REPORT.md); 제품 스키마 자체는 NOT RUN.

## 합의된 작업 순서 (A10 조건부)

공통 모델·오류·인증 계약 및 보안 선행 의존성 → books/버전 검증 → bookshelf_items/RLS → 추천 이력 및 대화 기록 → 통합 보안 검증. DB PR은 한 담당자씩 작성하고 상대 리뷰한다. 실제 스키마와 모든 보안 정책의 구현 및 검증은 별도 승인/게이트 대상이다.

## Domain B 제품 스키마 구현 (books·bookshelf_items)

마이그레이션 `supabase/migrations/20261205090000_domain_b_books_bookshelf.sql`, 테스트 `supabase/tests/domain_b_books_bookshelf_test.sql`. 위 표의 권장안을 따랐고, 세부 정책은 아래와 같이 **구현 제안**이다(팀 승인 대기).

- `books.id`는 앱 JSON의 UUID와 같다. 쓰기는 어떤 API 역할에도 부여하지 않는다(검수 파이프라인의 관리자 경로만). `review_status`는 `draft|reviewed|rejected`, `reading_burden`은 `light|medium|heavy`.
- **비활성(`is_active=false`)**: 새로 추천·저장하지 않지만, 이미 책장에 둔 사용자는 계속 본다.
- **권리·안전 철회(`withdrawn_at`+`withdrawn_reason in rights|safety`)**: 모든 사용자에게 숨긴다(책장 보유자 포함). 책장 행은 남고 앱은 "책 정보를 찾을 수 없어요"로 표시해 빼기만 허용한다. 물리 삭제는 `bookshelf_items`의 `ON DELETE RESTRICT`가 막는다.
- **공개 범위**: `anon`·`authenticated`는 `reviewed`+활성+미철회만 읽는다. `draft`·`rejected`는 누구에게도 보이지 않는다.
- **`bookshelf_items`**: 본인 SELECT/INSERT/DELETE만(UPDATE 없음). INSERT는 컬럼 GRANT `(user_id, book_id, catalog_version)`로 제한하고 `saved_at`은 서버 시각으로 덮어쓴다. BEFORE INSERT 트리거가 도서 행을 `FOR SHARE`로 잠근 채 검수·활성·미철회와 `catalog_version` 일치를 검사한다(직접 Data API 우회 차단).
- 모든 개인 정책에 `private.active_session()`을 적용해 로그아웃된 JWT의 읽기·쓰기를 거부한다.
- `recommendation_history`는 별도 마이그레이션(`20261205110000_domain_b_recommendation_history.sql`)으로 추가했다. 아래 "recommendation_history 구현" 참고.
- 앱 번들 15권은 2026-12-05에 `reviewed`로 바뀌었다. 서버 `books` 시드는 최민의 교차 검토 승인 뒤에 적용한다(적용 전 DB에는 도서 행이 없다).

**검증(2026-12-05)**: Supabase CLI가 없어 `supabase/postgres:17.6.1.003` 컨테이너에 모든 마이그레이션을 순서대로 적용하고 pgTAP을 실행했다. Domain A 15/15, Domain B 25/25 통과. 이 컨테이너에는 GoTrue가 없어 `auth.sessions`·`auth.jwt()`·`auth.uid()`를 최소 스텁으로 만들었다. 따라서 **NOT RUN**: 실제 Supabase 스택(`supabase test db`, lint, advisors), 실제 Auth 세션을 쓴 Data API 보안 테스트, 동시 저장·철회 경합.

## books 시드 (Domain B, 2026-12-05)

- 파일: `supabase/seeds/books_reviewed.sql`. `tool/generate_books_seed.py`가 `assets/data/books.reviewed.json`의 reviewed 도서로 생성한다. JSON을 고치면 다시 생성한다(`test/data/books_seed_test.dart`가 어긋남을 잡는다).
- 마이그레이션이 아니라 의도적으로 적용하는 데이터 적재 스크립트이다. `supabase/seed.sql`에 넣지 않은 이유는 pgTAP 테스트가 공개 도서 수를 고정 가정하기 때문이다.
- 다시 실행해도 안전하다(upsert). 기존 행은 내용 열만 갱신하고 `review_status`·`is_active`·`withdrawn_at`/`withdrawn_reason`은 바꾸지 않아, 일반 비활성화·검수 상태 변경·철회가 시드로 되살아나지 않는다. Docker Postgres에서 비활성(`is_active=false`)·`draft` 강등·철회 상태로 바꾼 뒤 시드를 다시 적용해 세 상태가 유지되고 변조한 제목만 복원됨을 확인했다.
- 도서 ID·ISBN·`catalog_version`은 번들 JSON과 같다. 파일명은 `books.reviewed.json`, 버전은 승인일 기준 v1(`2026.12.05-v1`)로 통일했다(승인일이 바뀌면 JSON·Flutter·시드·테스트를 함께 갱신, UUID 유지).
- 검증(Docker `supabase/postgres:17.6.1.003`, GoTrue 스텁): 마이그레이션 3개 → 시드 2회 적용 후 15권, 게스트(anon)가 15권 조회, 로그인 사용자가 시드 도서를 책장에 보관, 미등록 ID·오래된 버전은 23514로 거절, 철회 후 재시드해도 철회 유지.
- NOT RUN: 실제 `supabase test db`/lint/advisors, 실제 Auth API 세션 테스트, 운영 프로젝트 적용.

## recommendation_history 구현 (Domain B, 2026-12-05)

- 마이그레이션 `20261205110000_domain_b_recommendation_history.sql`, 테스트 `supabase/tests/domain_b_recommendation_history_test.sql`(24개).
- 위 계약 표의 컬럼·제약을 그대로 구현했다. `id`는 서버가 만들고 클라이언트는 `(user_id, book_id, catalog_version, request_id)`만 INSERT할 수 있다.
- INSERT 트리거 `private.validate_recommendation_offer`: 도서가 reviewed·active·미철회이고 `catalog_version`이 일치해야 하며(아니면 23514, 도서 행 `FOR SHARE` 잠금), 응답이 비어 있어야 하고, `recommended_at`은 서버 시각으로 정한다.
- UPDATE는 컬럼 GRANT로 `response`만 허용하고, 트리거 `private.guard_recommendation_response`가 null→`accepted|declined` 단회 전이와 다른 컬럼 불변을 강제한다.
- 같은 `request_id`로 다시 저장하면 `(user_id, request_id)` UNIQUE가 23505로 막는다. 이 값은 **사용자별**로만 유일하다(다른 사용자는 같은 값을 쓸 수 있음). 클라이언트는 23505를 곧바로 무시하지 않는다: 기존 행을 `(user_id, request_id)`로 읽어 `book_id`·`catalog_version`이 같으면 재시도로 보아 성공 처리하고, 다르면 같은 ID를 다른 데이터로 재사용한 것이므로 충돌 오류로 처리한다(Dart 저장소는 #29 병합 뒤 구현). DB 테스트는 재시도, 다른 책으로 재사용(기존 행 불변), 다른 사용자의 같은 값 허용을 확인한다.
- RLS: 읽기·쓰기·삭제 모두 본인 + `private.active_session()`. 삭제는 본인 기록 삭제 UX 확정 전이라도 개인정보 삭제 요구를 위해 허용했다. 변경하려면 팀과 합의한다.
- Domain A `domain_a_product_security_test.sql`의 "추천 이력 테이블 없음" 단언 1줄을 "RLS가 켜진 상태로 존재"로 바꿨다(이 테이블을 추가하면서 의도적으로 바뀜).
- 검증(Docker `supabase/postgres:17.6.1.003`, GoTrue 스텁): 이력 24/24, 책장 25/25, Domain A 15/15, POC 18/18 통과.
- NOT RUN: 실제 `supabase test db`/lint/advisors, 실제 Auth API 세션·동시성 테스트, Dart 저장소(서버 연동)는 Domain A #29와 같은 파일을 건드려 충돌하므로 #29 병합 후 진행.
