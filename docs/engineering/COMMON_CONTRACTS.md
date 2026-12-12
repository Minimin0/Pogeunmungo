# 공통 모델·오류·카탈로그 계약 (선행 PR A)

**상태: 구현 완료, 최민 리뷰 대기.** [Foundation 리뷰 합의](FOUNDATION_REVIEW_DECISIONS.md)의 A1·A2(일부)·A3·A4·A11·B12·B16·B17·B20을 코드로 옮긴 첫 공동 PR이다. 라우트·`interactionId`·`SfxPlayer`는 PR B에서 다룬다. 기준 계약은 [도메인](DOMAIN_CONTRACTS.md)·[DB](DATABASE_CONTRACT.md)이며, 이 문서가 구체화한 값과 아직 정하지 않은 값을 구분해 적는다.

## 파일

| 경로 | 내용 |
|---|---|
| `lib/shared/result/` | `Result<T>`(`Success`/`Failure`), `DomainFailure`, `DomainErrorCode` |
| `lib/shared/messages/messages_ko.dart` | `MessageKeys`, 한국어 문구 맵 `messagesKo`, `messageFor` |
| `lib/shared/catalog/taxonomy.dart` | `EmotionTheme`, `RestGoal`, 장르 허용 목록, `ReadingBurden`, `ReviewStatus` |
| `lib/shared/catalog/validators.dart` | UUID·날짜·ISBN 검증 |
| `lib/shared/catalog/book.dart` | `Book`, `BookReason`, `ReasonSource` |
| `lib/features/catalog/data/catalog_envelope.dart` | 카탈로그 JSON 봉투 파서 |
| `lib/features/catalog/domain/catalog_repository.dart` | `CatalogRepository` 인터페이스(구현 없음) |
| `lib/features/bookshelf/domain/` | `BookshelfItem`, `BookshelfRepository` 인터페이스(구현 없음) |
| `test/fixtures/catalog_synthetic.json` | 합성 도서 4권(실제 도서 아님, pubspec 에셋에 등록하지 않음) |

## 분류 slug

slug는 JSON·DB `text[]`·추천 입력이 공유하는 안정 ID다. 한글 표시명은 UI에서만 쓴다. 한 번 정한 slug는 바꾸지 않는다.

| 감정 테마 | slug | 휴식 목적 | slug |
|---|---|---|---|
| 지친 하루 끝에 | `tired_day` | 공감과 위로 | `comfort` |
| 불안한 밤에 | `anxious_night` | 복잡한 생각 정리 | `clear_mind` |
| 관계가 힘들 때 | `hard_relationships` | 다른 이야기에 몰입 | `escape_story` |
| 나를 미워하게 될 때 | `self_doubt` | 새로운 용기와 동기 | `courage` |
| 다시 시작하고 싶을 때 | `fresh_start` | 부담 없이 가볍게 쉬기 | `light_rest` |

- 테마·휴식 목적은 명세로 고정되어 Dart `enum`이다. 감정과 휴식 목적은 독립 항목이며 일대일 대응이 아니다.
- 장르는 명세에 목록이 없어 **임시 허용 목록**(`essay`, `novel`, `poetry`, `self_help`, `humanities`)이다. 데이터로 늘어날 수 있어 enum이 아니다. **최종 목록은 팀 합의 후 확정한다.**
- `ReadingBurden`: `light|medium|heavy`. `ReviewStatus`: `draft|reviewed|rejected`.

## 카탈로그 JSON

```json
{
  "catalogVersion": "2026.11.30-synthetic",
  "books": [ { "id": "…", "title": "…", "…": "…" } ]
}
```

- **파일 전체가 하나의 버전**을 가지며, 모든 도서의 `catalogVersion`은 그 값과 같아야 한다.
- 알 수 없는 필드는 거부한다(오타 방지). 오류 메시지는 `catalog.books[2].title`처럼 위치를 포함한다.
- 도서 ID와 ISBN은 파일 안에서 고유하다. ISBN이 없는 도서는 여러 권일 수 있다.
- 로컬 JSON이 카탈로그 원본이고 서버 `books`는 FK·버전 검증용이다. JSON↔서버 seed 일치 검증은 DB 마이그레이션 PR에서 추가한다.

### Book 필드 규칙

| 필드 | 규칙 |
|---|---|
| `id` | 소문자 하이픈 UUID |
| `title`, `author`, `catalogVersion`, `summary` | 비어 있지 않은 문자열 |
| `publisher`, `publishedOn`, `isbn`, `coverAsset` | **nullable**(합의 A4). 값이 있으면 `publishedOn`은 실제 달력의 `YYYY-MM-DD`, `isbn`은 체크섬이 맞는 ISBN-10/13이며 하이픈 없는 형태로 정규화 |
| `reviewStatus`, `readingBurden` | 위 enum slug |
| `isActive` | bool |
| `themes`, `restGoals`, `genres` | 비어 있을 수 없음, 중복·미등록 slug 금지 |
| `keywords` | 빈 배열 허용, 빈 문자열·중복 금지 |
| `recommendationReasons` | 아래 참고 |

`Book`은 `Book.fromJson`의 검증을 거쳐서만 만들어지므로(생성자 비공개) 모든 인스턴스가 계약을 만족한다. 테스트에서 도서가 필요하면 `test/support/catalog_json.dart`의 합성 JSON을 쓴다.

## 추천 이유 키 (A2, 일부 확정)

| 키 | 의미 |
|---|---|
| `theme:<slug>` | 해당 감정 테마로 추천될 때의 이유 |
| `goal:<slug>` | 해당 휴식 목적으로 추천될 때의 이유 |
| `default` | **필수.** 검수된 기본 이유 |

- 선택 순서는 **감정 테마 → 휴식 목적 → 기본 이유**다(가중치 40/30에 맞춤). 가중치 자체는 초기 가설이다.
- `theme:`/`goal:` 키는 **그 도서에 태그된** 테마·목적만 쓸 수 있다. 도서의 실제 태그와 이유가 어긋나지 않게 로드 시 검증한다.
- `Book.reasonFor(...)`는 문구와 함께 `ReasonSource`(`theme`/`restGoal`/`fallback`)를 반환한다. **UI는 `fallback`을 개인 맞춤 이유처럼 표시하면 안 된다.**
- **아직 정하지 않은 것:** 두 조건이 모두 일치할 때 문구를 합치는지 여부, 이유 문구의 길이·톤 가이드.

## 오류 계약

`Result<T>`는 `Success(value)` 또는 `Failure(DomainFailure)`다. `DomainFailure`는 `code`, `retryable`, `messageKey`만 가지며 토큰·원문·서버 예외 문자열을 담지 않는다. `DomainFailure.of(code)`는 코드별 기본값을 채운다.

| 코드 | 기본 `retryable` | 예 |
|---|---|---|
| `invalidInput` | false | 존재하지 않는 도서 ID(`MessageKeys.bookNotFound`) |
| `unauthenticated` | false | 로그인 필요 |
| `forbidden` | false | 권한 없음 |
| `consentRequired` | false | 저장 동의 필요 |
| `catalogMismatch` | **true** | 서버와 카탈로그 버전이 다름(갱신 후 재시도) |
| `conflict` | false | 이미 보관한 책 |
| `networkUnavailable` | **true** | 오프라인에서 서버 저장 |
| `storageFailure` | **true** | 저장 실패 |
| `audioFailure` | **true** | 재생 실패 |
| `unknown` | false | 분류되지 않은 실패 |

문구는 `messagesKo`(한국어 단일 맵)로 시작하며 다국어가 필요해지면 intl/ARB로 교체한다. 등록되지 않은 키는 일반 오류 문구로 대체된다.

## Repository 인터페이스 (구현은 후속 PR)

- `CatalogRepository`: `catalogVersion()`, `list()`, `getById(id)`. `list()`는 신규 추천·검색·서가에 표시할 `reviewed && active`만 반환한다. `getById`는 draft/rejected를 숨기고, 기존 책장의 일반 비활성 reviewed 도서만 제한적으로 열람할 수 있다. 없는 도서는 `invalidInput`이다. 제품 로더는 `CatalogEnvelope.fromPublicJsonString`으로 draft/rejected 번들을 거부하고, `recommendableBooks`·`publicById`를 Repository 경계에서 사용한다. 개발 fixture에는 기존 `fromJsonString`을 사용한다.
- `BookshelfRepository`: `list()`(최근 보관순), `save(bookId, catalogVersion)`, `remove(bookId)`, `dispose()`. 중복은 `conflict`, 버전 불일치는 `catalogMismatch`, 미검수·비활성 도서의 신규 저장은 `invalidInput`, `remove`는 멱등이다. 구현은 인증 변경을 구독해 캐시를 비우고 지연 응답을 버려야 한다(합의 B14). 로컬 `CatalogEnvelope.saveableById`가 신규 저장 후보를 판별하며 서버는 별도로 같은 트랜잭션에서 검증해야 한다.
- 시그니처는 두 담당자 승인 전 제안이다.

`Result<void>`의 성공값은 `Success(null)`이다. Dart에서는 `void`의 `valueOrNull`을 값으로 사용할 수 없으므로 `isSuccess`, `when` 또는 sealed switch로 판별한다.

**권리·안전 철회는 아직 별도 상태가 없다.** 철회 도서는 공개 JSON에서 제거하고 기존 책장 항목은 도서 상세 대신 이용 불가 상태를 보여 주는 보수적 운영안을 제안한다. 일반 비활성 도서와 철회 도서의 영속 구분 및 서버 SELECT/RLS 정책은 두 담당자가 합의한 뒤 DB 계약·마이그레이션에 반영한다. 현재 `reviewed && !isActive`만으로 철회 여부를 추론하지 않는다.

## 이번 PR에서 정하지 않은 것

- 장르 최종 목록, 두 조건 일치 시 이유 문구 합성 규칙
- 비활성 도서의 서버 공개 범위·권리/안전 철회 정책(B12 세부)
- 라우트·`interactionId`·`SfxPlayer`(PR B)
- 인증 모델과 `AuthRepository`(최민 소유), DB 마이그레이션, 실제 도서 데이터

## 검증

PR 본문에 `dart format`, `flutter analyze`, `flutter test`, iOS 시뮬레이터 빌드 결과를 기록한다. 시뮬레이터 실행과 실기기는 이번 범위 밖이다.
