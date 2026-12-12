# Phase 2-B3 · 카탈로그 ViewModel 보고서

작성일: 2026-12-01 · 브랜치: `feature/catalog-view-model`(`feature/catalog`, PR #9 위에 쌓음) · SDK: Flutter 3.47.2 / Dart 3.13.2

**범위:** 감정 서가·도서 검색 화면이 쓸 **상태 관리(ViewModel)**. 화면(위젯)·에셋·라우트 연결은 **이 PR에 없다**. 디자인 시안과 에셋이 정해지기 전에 화면 없이 검증할 수 있는 부분만 먼저 만들었다.

## 구현

| 파일 | 내용 |
|---|---|
| `lib/features/catalog/presentation/catalog_view_model.dart` | `CatalogViewModel`, `CatalogStatus` |
| `test/features/catalog/catalog_view_model_test.dart` | 테스트 27개 |

`CatalogViewModel({required CatalogRepository catalog})`는 `ChangeNotifier`이고 개인 책장 ViewModel(PR #10)과 같은 규칙을 따른다.

| 기능 | 동작 |
|---|---|
| `load()` | 카탈로그를 읽어 `loading → ready/error`. 다시 불러도 고른 테마·검색어는 유지. 다시 읽기를 시작하면 이전 읽기의 늦은 응답은 버림 |
| 대상 도서 | 신규 추천 대상(`Book.isRecommendable`)만. 비활성·초안은 서가·검색 결과에 나오지 않음 |
| `selectTheme(theme?)` | 감정 테마 필터(null이면 전체). 같은 값이면 알리지 않음 |
| `setQuery(text)` | 검색어. 입력 그대로 보관하고 검색에만 공백을 정리. 공백뿐이면 전체 |
| `clearFilters()` | 테마·검색어 초기화 |
| `visibleBooks` | 테마와 검색어를 **함께(AND)** 적용. 검색어가 있으면 기존 `searchBooks`의 점수 순서 |
| `isNoResults` | 읽기를 마쳤는데 보여 줄 책이 없을 때(디자인의 "결과 없음" 상태용) |
| `shelfCounts` | 5개 테마별 신규 추천 대상 도서 수(칩에 권수를 표시할 때) |
| 오류 | 읽기 실패 시 `error`와 `DomainFailure`(재시도 가능 여부 포함), 이전 목록은 비움 |
| 해제 | `dispose`를 여러 번 불러도 안전. 해제 후에는 알리지 않음 |

- 새 패키지·공통 파일(`lib/app/`, `lib/shared/`, `pubspec.yaml`) 변경 없음.
- 로컬 카탈로그만 쓴다. 카카오 외부 검색(PR #14)과 개인 책장 저장은 이 ViewModel의 범위가 아니다.

## 검증 결과

| 항목 | 결과 |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 통과 |
| `flutter analyze` | 이슈 0 |
| `flutter test` | 184개 통과 (기존 157 + 신규 27) |
| `git diff --check` | 통과 |
| 변경 감지 점검(mutation) 20건 | 19건 감지. 1건은 동등 변이(아래) |
| 시뮬레이터 / 실기기 / 화면 | **NOT RUN** (화면 없음) |

**테스트 중 발견·보강:** 처음 20건 중 4건이 살아남았다. 다시 읽는 도중에 이전 목록을 그대로 보여 주는 결함, 다시 읽기에 실패해도 이전 목록이 남는 결함을 잡는 테스트가 없었다. 두 테스트를 추가해 3건을 잡았다.

**남은 1건(동등 변이):** `_notify`의 해제 여부 확인을 지워도 테스트가 통과한다. 해제 뒤에는 모든 진입점이 앞에서 먼저 반환해 도달할 수 없는 방어 코드이기 때문이다. 일부러 남겨 둔 중복 방어다.

## 미확정·한계

- 화면 쪽 결정이 필요하다: 검색어 입력 지연(debounce) 여부, "결과 없음" 때의 안내 문구, 테마를 고르지 않은 처음 화면(전체 목록 대신 서가 목록으로 시작할지).
- 정렬은 검색어가 없으면 카탈로그 입력 순서이다. 최신순·가나다순은 정하지 않았다.
- 성능: 호출마다 검색을 다시 계산하지 않고 상태가 바뀔 때만 계산하지만, 15권 규모만 가정했고 측정하지 않았다.
