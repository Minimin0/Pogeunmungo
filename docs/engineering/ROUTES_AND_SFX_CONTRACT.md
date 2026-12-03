# 라우트·접근 영역·효과음 계약 (선행 PR B)

**상태: 구현 완료, 최민 리뷰 대기.** [Foundation 리뷰 합의](FOUNDATION_REVIEW_DECISIONS.md)의 A6(라우트·`interactionId`)·B15(`SfxPlayer`)를 코드로 옮긴다. 공통 모델·오류·카탈로그 계약(PR A)과 파일이 겹치지 않아 독립적으로 병합할 수 있다. 값은 두 담당자 승인 전 제안이다.

## 파일

| 경로 | 내용 |
|---|---|
| `lib/app/routes.dart` | 라우트 상수, `AppRoutes.routeFor(InteractionId)` |
| `lib/app/route_args.dart` | `BookCardArgs` |
| `lib/app/app_router.dart` | 인자가 필요한 라우트 생성(`generateAppRoute`) |
| `lib/app/pogeunmungo_app.dart` | 새 라우트 등록(자리표시 화면) |
| `lib/shared/space/interaction_id.dart` | `InteractionId` |
| `lib/shared/audio/` | `SfxId`, `SfxPlayer`, `NoopSfxPlayer`, `SfxScope` |
| `test/support/recording_sfx_player.dart` | 테스트 전용 기록용 `SfxPlayer` |

## 라우트

| 상수 | 경로 | 인자 | 소유 |
|---|---|---|---|
| `space` | `/` | - | 노대영(현재 임시 메뉴 화면) |
| `entrance` | `/entrance` | - | 노대영 |
| `bookSearch` | `/book-search` | - | 노대영 |
| `emotionShelf` | `/emotion-shelf` | - | 노대영 |
| `readingDesk` | `/reading-desk` | - | 노대영 |
| `bookCard` | `/book-card` | `BookCardArgs` | 노대영 |
| `bookshelf` | `/bookshelf` | - | 노대영 |
| `auth` | `/auth` | - | 최민 |
| `librarian` | `/librarian` | - | 최민 |
| `recommendation` | `/recommendation` | - | 최민 |
| `rest` | `/rest` | - | 최민 |

- **2026-12-03 갱신(노대영):** `bookSearch`·`emotionShelf`(검색 화면), `bookCard`(책 카드), `bookshelf`(나만의 책장)는 실제 화면으로 연결되었다(`lib/app/screen_hosts.dart`, 저장소 묶음 `lib/app/app_services.dart`). `readingDesk`(열람 책상 D05)는 `BookCardArgs`를 받으면 D05, 인자가 없으면 검색(E01)을 연다(V3 B07 "책 없음 → E01"). 나머지는 아직 자리표시다.
- 기존 여섯 경로 이름은 바꾸지 않았다. 새 경로는 모두 `FeaturePlaceholder`(준비 중)로 연결되며 각 담당이 실제 화면으로 교체한다.
- **`/`는 지금의 임시 `SpacePage`를 유지한다.** 초기 화면을 입장 화면으로 바꾸는 일은 공간 PR에서 하며, 그때 `test/widget_test.dart`의 홈 기준 테스트를 함께 갱신한다.
- 인자 라우트(`bookCard`)에 인자가 없거나 타입이 다르면 기존 `onUnknownRoute`의 "화면을 찾을 수 없습니다"(뒤로 가기 가능)로 이어진다.

### BookCardArgs

| 필드 | 규칙 |
|---|---|
| `bookId` | 비어 있지 않은 문자열. 형식·존재 검증은 카탈로그 조회(`getById`)가 한다 |
| `reasonText` | null 또는 비어 있지 않은 문자열. 직접 탐색으로 열면 null |
| `reasonIsPersonalized` | 테마·휴식 목적에 맞춘 이유일 때만 true. 기본 이유나 이유 없음은 false이며 이때 UI는 이유를 **개인 맞춤처럼 표시하지 않는다** |

`reasonIsPersonalized`는 PR A의 `ReasonSource`가 `theme`/`restGoal`이면 true, `fallback`이면 false로 채운다(호출 측에서 변환). 두 PR이 서로 의존하지 않도록 `ReasonSource`를 직접 쓰지 않았다.

## 접근 영역(`InteractionId`)

| id | 영역 | 열리는 라우트 |
|---|---|---|
| `librarianCounter` | 사서 카운터 | `librarian` |
| `emotionShelf` | 감정 서가 | `emotionShelf` |
| `readingDesk` | 열람 책상 | `readingDesk` |
| `myBookshelf` | 나만의 책장 | `bookshelf` |
| `myRoom` | 나만의 방 | `rest` |
| `exit` | 서점 퇴장 | `entrance` |

- id는 언어 비의존 안정 문자열(enum 이름)이다. **바꾸지 않고 추가만 한다.**
- 직접 메뉴와 공간 접근 영역이 같은 `InteractionId`를 쓰므로 이동 가능 여부와 상관없이 같은 화면에 접근한다.
- `exit`가 입장 화면으로 이동하는 방식(스택 교체 등)은 공간 화면이 정한다.

## 효과음

`SfxPlayer.play(SfxId)`는 `effects` 채널의 효과음만 다룬다. 사서 발화음(`voice`), 음악, 자연음은 오디오 컨트롤러를 거친다.

| `SfxId` | 명세 F09 | 호출 시점(예정) |
|---|---|---|
| `doorBell` | 서점 입장 종소리 | 입장 화면 → 공간 진입 |
| `footstep` | 나무 바닥 발걸음 | 아바타 이동 |
| `bookPlace` | 책을 책상에 내려놓는 소리 | 도서 추천 |
| `cardAppear` | 종이·표지 마찰음 | 책 카드 등장 |
| `pageTurn` | 책장 넘김 | 카드 전환 |
| `shelveBook` | 책을 서가에 꽂는 소리 | 책장 보관 |
| `lpStart` | 턴테이블 바늘·음악 시작음 | LP 재생(P1) |
| `doorClose` | 조용히 문 닫는 소리 | 서점 퇴장 |

구현(최민)이 지켜야 할 규칙:

- `play`는 **절대 던지지 않는다.** 재생 실패는 구현 내부에서 처리한다.
- 호출 측은 `footstep`을 이벤트마다 호출한다. **빈도 제한·중복 억제는 구현의 책임이다.**
- 음소거·볼륨·`dispose` 이후 호출의 정책은 구현이 정한다.

사용법:

```dart
// 앱 루트(bootstrap 등)에서 최민이 구현체를 연결한다.
SfxScope(player: realPlayer, child: const PogeunmungoApp());

// 화면에서는 scope가 없어도(테스트 등) 안전하게 호출한다.
SfxScope.of(context).play(SfxId.pageTurn);
```

scope가 없으면 `NoopSfxPlayer`가 쓰여 화면과 위젯 테스트는 별도 설정이 필요 없다. 이번 PR은 앱 루트에 구현체를 연결하지 않는다(구현이 아직 없음).

## 이번 PR에서 정하지 않은 것

- 공간 화면 자체(입장 화면, `/` 교체), 기준 월드 크기, 이동·충돌
- 실제 `SfxPlayer` 구현과 효과음 에셋, 음원 권리
- 책 카드·열람·검색 화면의 실제 UI
- `lpStart`를 `SfxPlayer`로 다룰지 음악 채널로 다룰지(P1에서 재검토)

## 검증

PR 본문에 `dart format`, `flutter analyze`, `flutter test`, iOS 시뮬레이터 빌드 결과를 기록한다. 시뮬레이터 실행과 실기기는 이번 범위 밖이다.
