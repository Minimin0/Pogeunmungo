# Domain A Development 02 — Guest Journey Vertical Slice

2026-12-02. **판정: 게스트 수직 슬라이스의 Flutter 로직·위젯 통합은 통과,
시뮬레이터 전 화면 수동 조작 검증은 미완료.** 제품 출시 또는 실제 개인정보
저장 승인이 아니다. 기준은 [Development 01](DOMAIN_A_DEVELOPMENT_01_REPORT.md),
[제품 명세](../PRODUCT_SPEC_V2.md), [Foundation 결정](FOUNDATION_REVIEW_DECISIONS.md),
[보안 계약](SECURITY_CONTRACT.md), [디자인 인계](../design/README.md)다.

## 기준·브랜치·커밋

- `git fetch origin --prune` 후 최신 `origin/develop`은
  `8dd027c978dff4c52ecafa1f06c272d3ce3debff`. 기존 #2·#3 및 Domain B의
  병합 기능을 재구현하지 않았다. 사용자의 기존 미커밋 아트 worktree와
  `feature/domain-a-development-01` 커밋을 보존했다.
- 공통 계약 전용 브랜치 `feature/shared-contract-hardening`:
  #2 공개 카탈로그·책장 계약 `3b44140` →
  #3 이유·라우트 계약 `4cae5514a933bb8119144655c336282fbca4fae2`.
  원래 Integration 02 커밋 `b9d84e5`, `073ddbe`를 최신 develop에 순서대로
  적용했다. 두 커밋은 별도 PR 검토 단위이며 #3은 #2에 의존한다. 원격 PR은
  생성·push하지 않았다.
- 수직 슬라이스 브랜치 `feature/domain-a-guest-journey`:
  Development 01 `c1d392f`에서 분기, 기존 #12 휴식·오디오 Draft를
  로컬 merge `9f720d2`로 결합했다. Domain B 소유 SpaceView의 선택적
  독립 에셋 레이어 `0be849c`를 별도 커밋으로 분리했다. 게스트 흐름·테스트·
  에셋 커밋은 `c2647d2d887cce4fd99737701f0264a95cc91652`.
  팀원 원본 브랜치·원격 PR은 변경하지 않았다.

## 실제 구현

앱 진입점은 게스트 입장 화면을 열고, 닉네임은 메모리에만 둔다. 입장 후 기존
`SpaceView`의 바닥 탭 이동·발 중심 충돌·근접 영역과 직접 메뉴를 사용한다.
몽글 카운터 근접 시 명시적 버튼으로 `LibrarianPage`를 열며, 기존 상태 머신의
감정·휴식 목적을 선택하면 `RecommendationEngine`과 `BookCardArgs`가 같은
도서·카탈로그 버전·검수 이유를 검증한다. 추천 카드는 한 권만 보이고,
재추천 제외·후보 소진·버전 오류를 표시한다. 추천 결과에서 휴식 공간으로
사용자가 선택해 이동하며, 음원 권리 확인 전에는 재생 소스가 없고 타이머만
조작할 수 있다. 퇴장·뒤로가기 후 공간 위치 또는 새 게스트 상태를 적절히
복구한다. 화면 버튼과 텍스트는 Flutter 위젯이다.

`debugCatalogBooks()`의 합성 도서 생성은 Dart `assert` 안에 두어 assert가
꺼진 릴리스 실행에서는 빈 목록을 반환한다. 실제 도서·카카오 API·서버 기록을
사용하지 않는다. 이 릴리스 경계의 **실제 릴리스 바이너리 검사는 NOT RUN**이다.
발화음은 권리 확인 전 무음이며 `SilentAudioPort`는 재생 요청 시 오류를
반환한다. 자동 재생은 없다.

현재 직접 명명 라우트 중 로그인·책장·검색 등 다른 기능은 기존
플레이스홀더를 유지한다. 이 슬라이스의 실제 화면 경로는
`GuestJourneyPage`의 콜백과 이름이 붙은 Flutter Route로 연결한다.
정식 전역 라우트 주입, 계정 전환, 제품 카탈로그 연결은 후속 통합 항목이다.

## 승인 정적 에셋

출처: `/Users/choimin/Downloads/Pogeunmungo_Team_Handoff.zip`
(ZIP SHA-256 `f01e4e67d5f6e2878354ad8bcef0417694ab39430c03f0ad52a8efef28dc3c56`).
아래 파일을 바이트 그대로 추출해 `assets/guest_journey/`에 두었다. 원본·
추가 제작 중인 에셋은 수정하지 않았다. `pubspec.yaml`에는 이 폴더만 추가했다.

| 앱 파일 | ZIP 내부 원본 | SHA-256 |
| --- | --- | --- |
| `shop_empty.png` | `Pogeunmungo_Assets/backgrounds/shop_empty.png` | `35f65854b922961a2dafe5c873ab8c88c53985e7bde6b802e8f8bb738ff6ff89` |
| `counter_labeled.png` | `Pogeunmungo_Assets/shop/counter_labeled.png` | `7d1a190f220e6b991da357059fb1cac8469590d033dbf3735ef5c93978ff6dd2` |
| `mongle_idle.png` | `Pogeunmungo_Assets/characters/animation/frames/mongle/expression_neutral/00.png` | `899f755de136ab91e213ba19fc616f0a9d3f660b369dbbf2ac8f070bac2fe0fc` |
| `visitor_idle.png` | `Pogeunmungo_Assets/characters/animation/frames/visitor/idle_up/00.png` | `2fe1fed8fbde7b2971be8f98001100d2739595e2abb0413769e7e6d3e057f6b0` |
| `rest_room.png` | `Pogeunmungo_Assets/backgrounds/rest_room.png` | `62d92bbcade242edd5eb7a237f6da67b37d3e1f5d032c7968004e2937d336ad8` |

배경·카운터·몽글·방문객은 독립 레이어다. B01의 카운터·몽글 좌표는
Handoff의 `LAYER_LAYOUT.json`을 기준으로 시범 배치했다. 월드 좌표,
방문객 크기·방향 전환 및 실기기 성능은 Domain B와 디자인 검수가 필요하다.

## 검증 근거

| 항목 | 결과 |
| --- | --- |
| 변경 Dart 파일 `dart format --output=none --set-exit-if-changed` | PASS |
| `flutter analyze` 수직 슬라이스 / 공통 계약 브랜치 | 양쪽 PASS, 오류 0 |
| `flutter test` 수직 슬라이스 | PASS, **586개 통과·1개 skip**. Development 01 기준 574개 통과·1개 skip 유지 |
| `flutter test` 공통 계약 브랜치 | PASS, 556개 통과 |
| 신규 게스트 위젯 통합 | PASS: A02 입장→B01 이동→B05 근접 CTA→C01 선택→D01 한 권·검수 이유→F01 타이머→복귀 |
| 후보 없음·초안 비노출·버전 오류·중복 전이·재입장 | PASS, 관련 위젯·도메인 테스트 |
| `flutter build ios --simulator --debug` | PASS, 최종 코드 Runner.app 생성 |
| iPhone 17 Pro 최종 빌드 설치·launch | PASS, PID 반환 및 A02 실제 캡처 |
| [A02 시뮬레이터 캡처](captures/domain_a_02/A02_simulator.png) | PASS, 화면·승인 배경·Flutter CTA 육안 확인 |
| B01/B05/C01/D01/F01 실제 시뮬레이터 조작·캡처 | **NOT RUN**. 설치된 Xcode 경로에 Simulator GUI가 없고 `open -a Simulator`가 앱을 찾지 못했다. 위젯 테스트는 이 항목의 대체 통과로 표시하지 않음 |
| 로컬 Auth 통합 테스트 | SKIP: `LOCAL_SUPABASE_URL`·`LOCAL_SUPABASE_KEY` 미지정. 게스트 슬라이스에서 서버를 사용하지 않음 |
| `git diff --check` | PASS |
| 실제 iPhone·RLS·JWT·Keychain·개인정보 삭제 | NOT RUN |

## 팀원 리뷰·남은 게이트

1. `feature/shared-contract-hardening`의 두 커밋을 순서대로 검토한다.
   `LocalCatalogRepository.list/getById`는 새 공개 정책과 달리 원본
   `catalog.books/byId`를 반환한다. `BookCardViewModel`은 원문 이유와
   boolean을 받는 경로가 남아 있다. 두 Domain B 파일의 수정은 상대 담당자
   소유이므로 이 슬라이스에서 변경하지 않았다. 공통 PR 적용 전에 정책·API
   합의와 어댑터 테스트가 필요하다.
2. `0be849c` SpaceView 에셋 레이어와 `GuestJourneyPage`의 앱 루트 연결은
   공통/Domain B 경계다. 노대영 리뷰 후 통합한다. 추가 디자인 에셋은 적용하지
   않았고 방향별 애니메이션도 이번 범위가 아니다.
3. 릴리스 바이너리에서 합성 도서가 제거되는지, 실제 시뮬레이터 각 화면과
   iPhone에서 시각·접근성·성능을 검증해야 한다. 실음원 사용권과 재생 품질도
   미검증이다.
4. 실제 개인정보 저장은 [보안 계약](SECURITY_CONTRACT.md)의 Keychain,
   로그아웃 JWT 잔여 효력, 동의 경합, 계정 전환 캐시, DB RLS·GRANT 및 삭제
   게이트를 통과하기 전까지 차단한다. 원격 Supabase·DB·PR 병합은 하지 않았다.

주요 변경 파일: `lib/app/guest_journey_page.dart`,
`lib/app/pogeunmungo_app.dart`, `lib/features/space/presentation/space_view.dart`,
`lib/features/librarian/presentation/librarian_page.dart`,
`lib/features/recommendation/{data/debug_catalog.dart,presentation/recommendation_page.dart}`,
`lib/features/audio/data/silent_audio_port.dart`,
`lib/features/rest/presentation/rest_page.dart`, `pubspec.yaml`, 위 5개 에셋,
`test/app/guest_journey_test.dart` 및 연결 테스트.
