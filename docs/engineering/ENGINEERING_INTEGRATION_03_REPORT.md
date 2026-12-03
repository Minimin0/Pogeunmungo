# Engineering Integration 03

**판정: 로컬 통합 검증 통과, 팀 리뷰 대기.** PR #24와 #25는 GitHub에서 현재 `MERGEABLE`이지만 둘 다 Draft이며 리뷰 결정이 없다. 원격 병합은 하지 않았다. 이 결과는 게스트·합성 데이터 통합 범위에 한하며 제품 출시나 실제 개인정보 저장 승인이 아니다.

## 기준과 보존

| 항목 | 실제 값 |
|---|---|
| 최신 `origin/develop` | `7f2731c142b2fd99bdbfce40526b6d855fcc77ca` (2026-12-03 재확인) |
| 원본 하드닝 | `feature/shared-contract-hardening` `4cae5514a933bb8119144655c336282fbca4fae2` |
| 원본 게스트 여정 | `feature/domain-a-guest-journey` `9016790b48a1ca5c07316df7bc3a8548bd330974` |
| 백업 브랜치 | `backup/integration-03-hardening-20261203`, `backup/integration-03-journey-20261203` (각 원본 HEAD) |
| 하드닝 검토 브랜치 | `feature/shared-contract-hardening-review` `4e2d32215808137bc3869d92f298920cfca695d7` |
| 게스트 통합 브랜치 | `feature/engineering-integration-03`; 검증한 코드 HEAD `0c502bc` (이 보고서 커밋 전) |
| 별도 worktree | `/private/tmp/pogeunmungo-hardening-review`, `/private/tmp/pogeunmungo-integration-03` |

메인 worktree의 `feature/original-asset-extraction` 미커밋 아트 파일, 원본 기능 브랜치, 기존 에셋은 수정하지 않았다. `git fetch origin --prune`만 원격 상태에 사용했다. 최신 디자인 기준 Team Handoff V2는 변경하지 않았고 디자인 전체를 재등록하거나 재설계하지 않았다.

## 이력 선택과 실제 충돌

게스트 브랜치에는 이전 하드닝 패치의 다른 SHA와 Auth/Librarian/Rest merge commit이 있다. 단순 rebase가 변경을 중복 적용할 수 있어, 최신 develop에서 하드닝 원본 두 패치를 cherry-pick한 뒤 원본 게스트 브랜치를 독립 통합 worktree에서 `--no-ff --no-commit`으로 병합했다. 검증된 Domain B 호환성 수정은 별도 하드닝 리뷰 브랜치에 두고, 그 브랜치를 게스트 통합 브랜치의 조상으로 병합했다. 따라서 PR #25의 기준은 PR #24이다.

| 충돌 파일 | 해결과 보존 근거 |
|---|---|
| `lib/app/pogeunmungo_app.dart` | 게스트 진입을 앱 홈으로 사용하면서 기존 `AppServices` 수명 관리, `screen_hosts.dart`, Domain B 라우트 연결을 유지했다. |
| `lib/features/space/presentation/space_view.dart` | 기존 `SpaceArt`와 Domain A의 개별 배경·캐릭터·장애물·scene 이미지 입력을 함께 남겼다. 월드 좌표 렌더링과 기존 fallback/테스트를 유지했다. |
| `pubspec.yaml` | Domain B 데이터·공간 이미지 경로와 기존 게스트 여정 에셋 경로를 함께 등록했다. 패키지 버전 변경은 없다. |
| `test/widget_test.dart` | 기존 메뉴의 placeholder·상태·오류 의미와 새 게스트 입장·대화·휴식 검증을 각각 유지했다. |

`test/app/routes_test.dart`와 `docs/engineering/ROUTES_AND_SFX_CONTRACT.md`는 자동 병합됐고 별도 충돌은 없었다. Domain B 화면 테스트는 새 게스트 홈에서 입장한 뒤 검색·카드·책장·열람을 검증하도록 조정했다. 공간 ticker가 돌아오는 화면에서는 `pumpAndSettle` 대신 고정 시간 `pump`를 사용해 테스트의 화면 반환 단언을 유지했다.

## 공통 계약과 구현 정합성

- `LocalCatalogRepository.list()`는 reviewed + active 도서만 공개하고, `getById()`는 draft/rejected를 숨긴다. 일반 비활성 reviewed 도서는 기존 책장 열람용으로 조회한다. 초안 번들 카탈로그는 정상 파싱되지만 공개 목록은 비어 있다.
- `BookCardArgs.forRecommendation`은 선택된 `Book`의 이유·출처와 카탈로그 버전을 사용한다. 기본 이유를 개인화로 표시하지 않는다. `BookCardViewModel`과 두 화면 호스트는 이제 타입이 지정된 `BookCardArgs`를 필수로 받는다. 추천 카드 로드 때 현재 카탈로그 버전과 도서 버전을 다시 확인한다.
- 초안 도서는 공개 `getById()`에서 보이지 않으므로 신규 저장 거절은 `catalogMismatch`가 된다. 조회 가능한 일반 비활성 도서는 `invalidInput`으로 신규 저장을 거절한다. 결과 코드 설명과 테스트를 맞췄다.
- 게스트 홈에서 `책 찾기`, `감정 서가`, `나만의 책장`, `열람 책상` 경로를 열 수 있다. Domain B의 `AppServices` 공유 카탈로그·책장과 검색→카드→저장/해제→책장·열람 테스트를 보존했다.
- Domain A의 입장→서점→몽글 대화→합성 추천→선택적 휴식 경로와 화면 이탈·재진입 테스트를 보존했다. 추천용 합성 도서는 release에서 `assert` 본문이 제거되어 공개되지 않는다.

## 검증 기록

| 검증 | 명령/근거 | 결과 |
|---|---|---|
| 최신 원격 | `git fetch origin --prune` 두 차례 | PASS, develop `7f2731c` 유지 |
| Dart 형식 | `dart format --output=none --set-exit-if-changed lib test` | PASS, 146개 검사·변경 0. 게스트 원본에서 넘어온 테스트 1개를 통합 브랜치에서만 포맷했다. |
| 정적 분석 | `flutter analyze` | PASS, 문제 0 |
| 하드닝 전체 테스트 | `flutter test --reporter expanded` | PASS, 655개 |
| 통합 전체 테스트 | `flutter test --reporter expanded` | PASS, **686개 통과·1개 skip**. 기존 586개 통과·1개 skip 기준보다 검증 수가 늘었다. |
| Domain B 화면 연결 | `test/app/screen_wiring_test.dart` 포함 전체 테스트 | PASS, 검색·카드·책장·열람 경로 |
| Domain A 여정 | `test/app/guest_journey_test.dart` 포함 전체 테스트 | PASS, 입장·대화·추천·휴식 |
| iOS Simulator Debug 빌드 | `flutter build ios --simulator --debug` | PASS, `build/ios/iphonesimulator/Runner.app` |
| 변경 공백·충돌 | `git diff --check`, `git diff --cached --check`, 미해결 충돌 목록 | PASS, 미해결 충돌 0 |
| 실제 시뮬레이터 조작·화면 캡처 | 이번 작업에서 실행하지 않음 | **NOT RUN** |
| 로컬 Supabase Auth 통합 | 로컬 URL/키가 없어 `test/features/auth/supabase_auth_repository_local_test.dart` skip | **NOT RUN** |
| 제품 DB/RLS·실기기 | 이번 작업 범위 밖 | **NOT RUN** |

전체 테스트 로그는 `/private/tmp/pogeunmungo-hardening-review-test.log`와 `/private/tmp/pogeunmungo-integration-03-full.log`에 남겼다. 테스트 삭제·완화는 없고, 테스트 fixture는 합성 데이터다. Git diff에는 신규 비밀 파일이나 제품 DB 마이그레이션이 없다.

## PR 및 병합 판정

1. [PR #24 — 공통 계약·Domain B 호환성](https://github.com/Minimin0/Pogeunmungo/pull/24): `develop` 대상 Draft, 현재 GitHub `MERGEABLE`, 리뷰 결정 없음. 최민·노대영이 공개 카탈로그, 오류 코드, BookCardArgs/화면 호스트를 검토한 뒤 Ready/병합 판단이 필요하다.
2. [PR #25 — 게스트 여정 통합](https://github.com/Minimin0/Pogeunmungo/pull/25): #24 브랜치 대상 Draft, 현재 GitHub `MERGEABLE`, 리뷰 결정 없음. #24 병합 후 base를 `develop`으로 바꾸고 최신 CI·충돌·화면 경로를 재검증한다. 리뷰 없이 병합하지 않는다.

`MERGEABLE`은 Git 충돌이 없다는 현재 GitHub 계산 결과일 뿐 코드·정책 승인이나 CI 통과가 아니다. 두 PR의 `statusCheckRollup`은 조회 시 비어 있었다.

## 남은 결정과 위험

- **팀 정책 결정:** 일반 비활성 reviewed 도서를 ID 직접 조회까지 허용할지, 기존 책장 상세로만 제한할지. 현재 로컬 저장소는 직접 ID 조회를 허용한다. 권리·안전 철회를 일반 비활성과 구분할 제품 DB 필드 및 노출 정책은 승인 전이다.
- **제품 데이터:** 기본 앱의 카탈로그는 미검수 초안이라 검색 공개 결과가 비어 있고, 게스트 추천은 개발용 합성 데이터만 사용한다. 실제 검수 도서와 권리 검증 전 출시 불가.
- **보안:** 실제 사용자 대화 저장, 세션 지속, 로그아웃 JWT 잔여 효력, RLS 읽기/쓰기, 삭제 경합은 이번 로컬 게스트 통합으로 검증되지 않았다. 실제 개인정보 저장 연결 금지.
- **기기/디자인:** 시뮬레이터 실제 조작과 실기기 성능·오디오·애니메이션 검증을 별도로 해야 한다. 게스트 여정이 사용한 기존 에셋 5개의 최신 Team Handoff V2 대응 여부는 담당자 디자인 리뷰 대상이다.

## 다음 순서

노대영은 PR #24의 Domain B 영향과 비활성/철회 정책을 리뷰한다. 최민은 PR #25의 Domain A 여정 및 앱 루트 상태를 리뷰한다. 두 담당자의 계약 합의 후 #24를 먼저 검토·병합하고, #25의 base를 develop으로 변경해 CI·실제 시뮬레이터 여정·iOS 실기기 검증을 진행한다. 제품 DB와 실제 개인정보 저장은 별도 보안 게이트를 통과한 후에만 연결한다.
