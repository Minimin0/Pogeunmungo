# Phase 2-B4 · 개인 책장 저장소·뷰모델 보고서

검증일: 2026-11-30 · 브랜치: `feature/bookshelf`(`feature/catalog`, PR #9 위에 쌓음) · SDK: Flutter 3.47.2 / Dart 3.13.2

**범위:** PR #2의 `BookshelfItem`·`BookshelfRepository`와 PR #9의 `CatalogRepository` 위에 얹는 게스트 메모리 책장 저장소와 책장 화면용 뷰모델. 책장·도서 카드 **화면(UI)**, 서버(Supabase) 연동 책장, 실제 `AuthRepository` 연결은 **이 PR에 없다**.

## 구현

| 파일 | 내용 |
|---|---|
| `data/memory_bookshelf_repository.dart` | `MemoryBookshelfRepository`: 세션 메모리에만 보관하는 `BookshelfRepository` |
| `presentation/bookshelf_view_model.dart` | `BookshelfViewModel`, `BookshelfEntry`, `BookshelfStatus` |

### 저장소 규칙
- 목록은 최근 보관 순(`savedAt` 내림차순, 같은 시각이면 나중에 보관한 것이 먼저).
- `save`: 정규 UUID가 아니면 `invalidInput`, 카탈로그에 없거나 버전이 다르면 `catalogMismatch`(재시도 가능), 중복은 `conflict`, 카탈로그 읽기 실패는 그대로 전달. **새로 보관할 수 있는 도서는 검수되고 활성인 도서뿐**이며 아니면 `invalidInput` + `MessageKeys.bookNotFound`.
- `remove`: 보관하지 않은 도서도 성공(멱등).
- **사용자가 바뀌면 항목을 모두 비운다**(게스트→로그인, A→B, 로그아웃). 게스트 책장은 로그인 책장으로 자동 병합하지 않는다(합의 B13). 같은 사용자의 반복 이벤트는 무시한다. 정규 UUID가 아닌 사용자 ID는 이전 데이터를 남기지 않도록 비우고 게스트로 취급한다. 스트림 오류는 무시한다.
- **사용자가 바뀌기 전에 시작한 저장이 늦게 끝나면 버린다**(`forbidden`, 합의 B14의 "지연 응답 제거").
- 인증은 `Stream<String?>`(사용자 ID, 게스트는 null)로 받는다. PR #6(최민)의 `AuthSnapshot`에 의존하지 않으며, 그쪽이 병합되면 `AuthRepository.changes.map((s) => s.userId)` 같은 얇은 어댑터로 연결한다.

### 뷰모델 규칙
- 항목은 저장소에서, 도서 정보는 카탈로그에서 읽는다. 카탈로그에서 비활성이 된 도서는 `isRetired`로 표시되고 책장에 남는다(합의 B12). 카탈로그에 없는 도서는 `book == null`인 항목으로 남아 사용자가 뺄 수 있다.
- `save`는 현재 카탈로그 버전을 함께 보낸다. `save`·`remove`가 성공하면 로딩 표시 없이 다시 읽고, 실패는 `Result`로 돌려주며 목록 상태는 바꾸지 않는다.
- `onSessionChanged()`: 항목을 즉시 비우고 다시 읽으며, **그 전에 시작한 늦은 읽기 결과는 버린다**.
- `dispose()`는 여러 번 호출해도 안전하다.

## 테스트 중 발견·수정

- **이중 해제 예외(코드):** 처음 `dispose()`는 `ChangeNotifier.dispose()`를 그대로 두 번 호출할 수 있어, 소유자가 방어적으로 한 번 더 해제하면 예외가 났다. 호출이 여러 번이어도 안전하도록 고치고 전용 테스트를 추가했다. **같은 패턴이 `SpaceViewModel`(PR #4~#7 계열)에도 있어 해당 브랜치에서 따로 고친다.**
- 린트 2건(`prefer_initializing_formals`)은 수정했다.

## 검증 결과

| 항목 | 결과 |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 통과 |
| `flutter analyze` | 이슈 0 |
| `flutter test` | 204개 통과 (기존 25 + PR #2의 84 + PR #9의 48 + 신규 47) |
| `git diff --check` | 통과 |
| `flutter build ios --simulator --debug` | 통과 |
| 변경 감지 점검(mutation) 16건 | 15건 테스트가 실패해 감지, **1건 통과(동등 변형)** |
| 시뮬레이터 실행 / 실기기 | **NOT RUN** (UI 없음) |

감지된 15건: 사용자 변경 시 비우기 제거, 지연 저장 버리기 제거, 중복 허용, 버전 검사 제거, 비활성 도서 보관 허용, 같은 사용자 이벤트 무시 제거, 정렬 동률 규칙 반전, 없는 도서 오류 변환 제거, 게스트 항목에 사용자 ID 부여, 오래된 읽기 결과 적용, 계정 변경 시 즉시 비우기 제거, 저장 후 새로고침 제거, `dispose` 멱등 제거, 비활성 표시 반전, 저장 시 카탈로그 버전 무시.

**통과한 1건(동등 변형):** 뷰모델의 알림 가드(`if (!_disposed) notifyListeners()`) 제거. 해제 뒤에는 `_isStale`이 모든 비동기 경로를 먼저 막고 `load`/`onSessionChanged`/`save`/`remove`가 해제 여부를 먼저 확인하므로 이 가드에는 도달할 수 없다. 테스트가 약한 것이 아니라 중복 방어라서 동작이 달라지지 않는다. 방어를 위해 남겨 두었다.

## 미확정·한계

- **서버 연동 책장은 없다.** 지금은 로그인 사용자의 항목도 메모리에만 보관한다(앱 종료 시 소멸, 서버에 저장되지 않음). 제품 DB·RLS 계약 승인과 `books`/`bookshelf_items` 마이그레이션(2-B5, Supabase CLI·Docker 필요) 후 별도 구현을 추가하고 `AuthRepository` 상태에 따라 고른다.
- **"비활성·미검수 도서는 새로 보관할 수 없다"는 제 판단이다.** 합의 문서는 기존 항목 유지만 정했다. 사용자가 비활성 도서에 도달할 경로가 없어 실제로는 호출되지 않지만 계약으로 굳히기 전에 확인이 필요하다.
- 책장·도서 카드 화면, `AuthRepository` 어댑터, 로그인 전 "게스트 책장은 로그인하면 사라진다" 안내 UI는 후속이다.
- 실제 계정 전환·로그아웃 통합 테스트(A→로그아웃→B)는 `AuthRepository` 연결 후 가능하다(현재는 사용자 ID 스트림 단위 테스트).
