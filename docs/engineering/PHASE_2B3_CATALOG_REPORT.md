# Phase 2-B3 · 카탈로그 로컬 저장소·검색·감정 서가 보고서

검증일: 2026-11-30 · 브랜치: `feature/catalog`(`feature/common-models`, PR #2 위에 쌓음) · SDK: Flutter 3.47.2 / Dart 3.13.2

**범위:** PR #2의 `Book`·`CatalogEnvelope`·`CatalogRepository` 위에 얹는 **순수 Dart 로직**. 화면(감정 서가·검색·책 카드 UI), 번들 에셋 등록, 실제 도서 데이터는 **이 PR에 없다**(실제 도서는 검수·권리 확인 전이고 에셋 등록은 공유 파일 `pubspec.yaml` 변경이다).

## 구현

| 파일 | 내용 |
|---|---|
| `domain/search_text.dart` | `normalizeSearchText`: 풀어쓴 한글 자모를 조합형으로 합침(NFD→NFC), 라틴 소문자화, 공백 정리 |
| `domain/book_search.dart` | `searchBooks`: 제목·저자·키워드 로컬 검색, 단어 AND, 점수 순위 |
| `domain/emotion_shelf.dart` | `emotionShelf`, `emotionShelves`: 감정 테마별 서가 |
| `data/local_catalog_repository.dart` | `LocalCatalogRepository`: 주입된 로더로 카탈로그를 읽는 `CatalogRepository` 구현 |

- **한글 정규화:** Dart에는 유니코드 정규화가 내장되어 있지 않아, 초성+중성(+종성) 자모와 "종성 없는 음절+종성 자모"를 조합하는 알고리즘을 직접 구현했다(합의 B18의 "정규화 검토"). 호환 자모(ㄱ 등)와 합칠 수 없는 낱자모는 그대로 둔다. 초성 검색은 P0 제외.
- **검색:** 검색어·대상 모두 정규화한 뒤 부분 문자열로 일치시키며 정규식으로 해석하지 않는다. 검색어의 모든 단어가 어딘가에 일치해야 한다. 점수는 단어마다 제목 3·저자 2·키워드 1 중 최댓값의 합이며 같으면 카탈로그 순서를 유지한다. 빈 검색어는 빈 목록.
- **서가:** 도서가 없는 테마도 빈 목록으로 포함(UI가 빈 상태를 보여줄 수 있도록)하고 한 도서가 여러 테마에 태그되면 각 서가에 나온다.
- **저장소:** 처음 요청될 때 한 번만 읽고 동시 요청은 한 번의 읽기를 공유한다. **실패는 보관하지 않아** 다음 호출이 재시도한다(읽기 오류 = 재시도 가능한 `storageFailure`, 카탈로그 데이터 오류 = 재시도 불가 `unknown`). 실패에 경로·원문을 담지 않는다. `getById`는 없는 ID와 형식이 틀린 ID를 모두 `invalidInput` + `MessageKeys.bookNotFound`로 처리하며 비활성 도서는 계속 돌려준다(기존 책장 열람, 합의 B12).
- **비활성·미검수 도서:** `list`/`getById`는 모두 돌려주고, 검색·서가는 호출 측이 `isRecommendable`로 거른 목록을 넘기는 방식이다.

## 테스트 중 발견·수정

- **정렬 안정성 약점(테스트):** 검색 순위의 "같은 점수는 카탈로그 순서 유지" 테스트가 3권짜리라 보조 키를 지워도 통과했다(Dart 정렬은 작은 리스트에서 우연히 안정적). 200권 테스트를 추가한 뒤 보조 키를 지우면 실패하는 것을 확인했다.
- **동기 예외 로더(경합):** 처음 설계(`finally`에서 진행 중 상태를 비움)는 로더가 동기적으로 던지면 실패한 시도가 계속 남아 재시도가 막힐 수 있었다. 완료 후(`whenComplete`)에 비우도록 하고, 동기 예외 테스트를 추가했다. 일부러 이전 설계로 되돌리면 이 테스트가 실패하는 것을 확인했다.
- **테스트 오류(코드 아님):** 형식이 틀린 ID 테스트에서 `toUpperCase()`가 숫자뿐인 합성 ID를 바꾸지 못해 존재하는 ID가 조회됐다. 코드는 정상이었고 테스트 입력을 바꿨다.

## 검증 결과

| 항목 | 결과 |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 통과 |
| `flutter analyze` | 이슈 0 |
| `flutter test` | 157개 통과 (기존 25 + PR #2의 84 + 신규 48) |
| `git diff --check` | 통과 |
| `flutter build ios --simulator --debug` | 통과 |
| 변경 감지 점검(mutation) 16건 | 16건 모두 테스트가 실패해 감지, 복원 후 통과 |
| 시뮬레이터 실행 / 실기기 | **NOT RUN** (UI 없음) |

## 미확정·한계

- 실제 도서 15권 데이터, `assets/data/books.json` 등록, 서버 `books` seed 일치 검증은 하지 않았다. 합성 픽스처(`test/fixtures/catalog_synthetic.json`)만 사용했다.
- 검색은 부분 문자열 일치이며 오타 허용·초성·형태소 분석은 없다. 점수 가중치(3/2/1)는 제 판단값이다.
- 성능: 호출마다 모든 도서를 정규화한다. 15권 규모에서는 무시할 수 있지만 규모가 커지면 캐시가 필요하다(측정하지 않음).
