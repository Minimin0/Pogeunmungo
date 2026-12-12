# Phase 2-B4 · 책 카드 ViewModel 보고서

작성일: 2026-12-01 · 브랜치: `feature/book-card-view-model`(`feature/bookshelf`, PR #10 위에 쌓음) · SDK: Flutter 3.47.2 / Dart 3.13.2
**상태: 로컬 작업, 커밋·push·PR 없음(사용자 지시로 보류).**

**범위:** 책 카드(앞면·뒷면)와 저장 완료 표시가 쓸 **상태 관리(ViewModel)**. 화면(위젯)·에셋·라우트 연결은 없다.

## 구현

| 파일 | 내용 |
|---|---|
| `lib/features/book_card/presentation/book_card_view_model.dart` | `BookCardViewModel`, `BookCardStatus` |
| `test/features/book_card/book_card_view_model_test.dart` | 테스트 39개 |

`BookCardViewModel({catalog, shelf, bookId, reasonText?, reasonIsPersonalized})`는 `ChangeNotifier`이다. 인자는 `BookCardArgs`(PR #3)와 같은 규칙(ID만, 이유는 받은 문구만, 이유 없이 맞춤 불가)을 따르되 그 파일에 의존하지 않는다.

| 기능 | 동작 |
|---|---|
| `load()` | 카탈로그에서 ID로 조회 + 책장에서 보관 여부 확인. `loading → ready/error`. 비활성 도서도 열람 가능. 다시 불러도 보던 면 유지 |
| 추천 이유 | 받은 `reasonText`만 노출(`reason`, `hasReason`). 직접 탐색이면 없음. 기본 이유는 `reasonIsPersonalized=false` |
| `flip()` | 앞면↔뒷면. 로딩 전·해제 후 무시 |
| `isSaved` / `isSavedKnown` | 책장 목록을 못 읽어도 카드는 열리며 보관 여부는 "모름" |
| `canSave` | 준비됨 + 신규 추천 대상(검수·활성) + 미보관 + 처리 중 아님. 비활성·초안은 새로 보관 불가 |
| `save()` | 현재 카탈로그 버전으로 보관. 성공 시 `isSaved`와 `savedNotice`. 이미 보관(`conflict`)이면 `isSaved`만 정리하고 알림은 끔. 처리 중 재요청은 저장소를 부르지 않고 `conflict`로 실패 |
| `remove()` / `canRemove` | 책장에서 빼기. 실패하면 `isSaved` 유지. 처리 중이면 거부 |
| `dismissSavedNotice()` | D08 저장 완료 알림 닫기 |
| `refreshSaved()` | 계정 전환 후 책장 재확인. 먼저 시작한 늦은 응답은 버림 |
| 해제 | `dispose` 중복 호출 안전, 해제 후 알림 없음 |

공통 파일(`lib/app/`, `lib/shared/`, `pubspec.yaml`) 변경 없음. 새 패키지 없음.

## 검증 결과

| 항목 | 결과 |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 통과 |
| `flutter analyze` | 이슈 0 |
| `flutter test` | 243개 통과(기존 204 + 신규 39) |
| `git diff --check` | 통과 |
| 변경 감지 점검(mutation) 20건 | 19건 감지, 1건 동등 변이 |
| 시뮬레이터 / 실기기 / 화면 | **NOT RUN**(화면 없음) |

처음 20건 중 6건이 살아남았다(저장 중 충돌 코드, 늦은 읽기 응답 폐기, 책장 확인 실패 시 "모름" 복귀, 저장 중 빼기 거부, 다시 읽기 실패 시 이전 책 잔존). 테스트 4개를 추가해 5건을 잡았다. 남은 1건은 해제 뒤 `notifyListeners` 보호문으로, 모든 진입점이 먼저 반환해 도달할 수 없는 방어 코드(동등 변이)다.

## 미확정·한계

- 화면 정책 결정이 필요하다: 비활성 도서 카드에서 "이미 새 추천에서 빠진 책" 안내를 보일지, 보관 실패(`catalogMismatch`)를 어떤 문구·동작으로 보일지.
- 책 카드 화면은 팀 Pilot의 D01 규격(`LAYER_LAYOUT.json`)을 따라야 하며, 이 ViewModel은 화면 구성과 무관하다.
- 로그인 사용자 책장은 서버(Supabase) 구현이 승인된 뒤 연결되며, 현재 `MemoryBookshelfRepository`는 메모리에만 보관한다.
- PR #10(책장 ViewModel)과 #9(카탈로그)가 먼저 병합되어야 이 브랜치를 PR로 올릴 수 있다.
