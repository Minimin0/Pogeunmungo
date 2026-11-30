# Flutter 구현 명세 | Domain A / B

## 공통 경계
- 화면 ID는 디자인 상태의 고유 참조 키. route는 팀 공통 PR의 상수/타입을 사용한다. 기존 `AppRoutes`를 중복 생성하지 않는다. route/arg 변경은 작은 PR과 양쪽 테스트.
- View는 UI와 접근성, ViewModel/Controller는 상태/이벤트, Repository는 IO/도메인 오류. `lib/poc`를 제품에 import하지 않는다. 실제 데이터 전 검수된 fixture만.
- 화면을 PNG로 렌더링하는 구현 금지. PNG는 `docs/design/references` 참조용. 장면 아트와 UI 위젯을 별도 레이어로 구현.

| 상태군 | 담당 | 권장 구현 경계 | UI 입력/출력 |
|---|---|---|---|
| A01–A05 | B | features/space/entry | 게스트 닉네임, 입장/로그인 의도 |
| B01–B09 | B | features/space | 월드 좌표, 이동, 접근 ID, typed route |
| C01–C08 | A | features/librarian + recommendation | DialogueState/Event, 현재 선택, offer |
| D01–D08 | B | features/catalog | bookId, 표시 이유(선택), 출처, 보관 요청 |
| E01–E06 | B | features/catalog | 검색어·테마 slug·검색 결과 |
| F01–F06 | A | features/rest + audio | AudioState, 채널별 명령 |
| H01/H02/H04 | A | 안전/추천 | safetyRedirect 및 DomainFailure |
| H03/H05–H07 | 공동 | app 및 shared 상태 | 복구 콜백, 방문 종료(계정 삭제 아님) |
| I01–I06 | A | features/auth | AuthSnapshot, 인증 이벤트, 전환 gate |
| J01–J05 | B(전환 공동) | features/bookshelf | bookId+catalogVersion, Auth 변경 |
| K01–K11 | A | 설정/기록/개인정보 | 동의·조회·삭제·로그아웃 |
| L01/L03 | A | 추천/오디오 | noCandidate, audioFailure |
| L02 | 공동 | 카탈로그/저장 호출자 | catalogMismatch |

## 공간 계산
`scale = min(viewportWidth/worldWidth, viewportHeight/worldHeight)`; letterbox offset=(viewport - scaledWorld)/2; screenPoint=worldPoint*scale+offset. 역변환은 offset 제거 후 scale 나눔, viewport 밖은 무시. 월드 기준 크기는 시안과 독립 아트 확정 후 결정(390×844은 폰 전체 논리 크기이지 월드 크기가 아님). 발 중심 pivot, collider와 접근 영역 분리, y 오름차순 깊이 정렬, 동률 안정 ID. dt·충돌 substep·벽 슬라이딩을 실제 프레임에서 검증. 이동 불가 시 재선택/직접 메뉴, 경로 탐색 없음. 배경/가구/캐릭터와 HUD·조이스틱 분리. 앱 비활성·터치 cancel 시 속도 0.

## 화면 상태 계약
- Auth: guest/authenticated/expired. 인증 제출 전에 guest shelf 있으면 J05; 취소·실패 시 보존, 성공 시 초기화 후 계정 자료 조회. 로그인 강제 금지.
- 추천: offered/noCandidate/catalogMismatch/safetyRedirect. 로딩 중 취소 후 응답 무시; 중복 offer 방지; 실제 선정 근거만 이유로 표시. 응답 기록과 보관은 별도. 서버 기록 실패 시 로컬 사용을 계속할지 명확히 안내.
- 책장: 세션 메모리/계정 목록 분리. 보관 성공·중복·실패를 구분하고 `bookId`와 버전 전달. 비활성 일반 도서 유지 방향, 권리 철회 별도 정책. Auth 변경 시 캐시/구독/이전 async 응답 차단.
- 저장: 기본 false. 로그인+동의 전 원문 전송 금지. 저장 요청 단위 원자성 및 철회 경합 검증. 동의/철회 UI와 저장 결과를 실제 응답에 연결. 이전 대화 포함 여부는 명시적 합의 필요.
- 오디오: music/nature/effects/voice. music/nature 독립, 효과음과 발화 sfxVolume 공유. 비동기 오류 스트림 처리, mute 복원, lifecycle/dispose. SfxPlayer는 no-op 대체 가능. P1 타이머·백그라운드·잠금 화면 제어는 P0에서 제외.
- 안전: 규칙 기반 감지는 제품에서 구현 및 검증 필요; 도움 버튼만으로 탐지 완료로 표기 금지. 일반 대화·추천·voice 정지; 안전 안내 이후 자동 재추천 없음.

## QA acceptance
- 화면별 SCREEN_TRANSITIONS 기준의 정상/실패/뒤로/취소 검증. 같은 화면 변형은 상태 전이 테스트로 검증.
- 390×844 및 작은 화면·큰 화면에서 SafeArea/키보드/스크롤/텍스트 확대 확인. 접근성 직접 메뉴·VoiceOver·reduced motion.
- 서버 동작은 synthetic local에서만. 개인 데이터 실사용 전 Keychain, 로그아웃 잔여 JWT, 동의 경합/원자성, RLS/GRANT, 삭제/백업 정책 검증.
- 실제 iPhone Profile FPS/메모리·오디오 청취/서명 NOT RUN이면 그대로 표시. `dart format`, `flutter analyze`, `flutter test`, iOS simulator, `git diff --check` 결과 PR 첨부. 문서의 시안은 검증 결과가 아니다.
