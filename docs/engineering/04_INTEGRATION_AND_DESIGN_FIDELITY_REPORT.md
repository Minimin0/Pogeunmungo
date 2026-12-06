# 04 — Integration Readiness & Design Fidelity

검증일: 2026-12-06. 상태: **부분 완료**. Domain A의 C01 화면 배치는 개선했으며 #42와 #45의 로컬 결합은 빌드와 회귀 테스트를 통과했다. A02는 팀원 소유 화면의 디자인 차이가 커서 제품 시각 검수 통과 상태가 아니다. 전체 앱 조작 여정, 실기기, 운영 개인정보 저장도 검증 또는 승인되지 않았다.

## 1. 기준과 PR 상태

| 항목 | 확인 결과 |
| --- | --- |
| `origin/develop` | `39af8e846e2add1e8f6ecc13bf1323147be0f39a` |
| #37 추천 기록 DB | OPEN, CONFLICTING, `52192ae3018fb9282a5e21050536c7afbbb9219a` |
| #42 Domain A | OPEN, Draft, 원격 확인 시 `28c2e24f3358b4983d2c1e31c232dea618f027aa`; 이 보고서와 함께 갱신 예정 |
| #43 오디오 | OPEN, `4f67436ed51d430014a1e8e6f4e4eda8ee80e152` |
| #44 공간 | OPEN, `e1d5433034cc823f5e3fed8a9f889d6421301cd0` |
| #45 Domain B 통합 | OPEN, `fb4ae3b855a03a822c2d89271c8035531439ac8d` |

기존 01~03 보고서, 제품·DB·보안 계약, Team Handoff V2 원본을 읽고 변경 범위를 확인했다. 원래 작업 공간의 미커밋 아트와 팀원 원격 브랜치는 변경하지 않았다.

## 2. #42와 #45의 중복·누락

`git merge-base origin/feature/librarian-user-data-completion origin/integration/domain-b-20261205`는 `daa5b27239e34e4ad09aa7d542951d7c8863d047`이다. #45에는 해당 시점까지의 #42가 포함된다. 이후 #42의 `9dc2d0d`(C01/F01), `135e969`(증거), `18cecd5`(15·30·60분 타이머), `28c2e24`(보고서), 이번 `ffd65f5`(C01 배치)은 포함되지 않았다. 패치 동등 변경은 발견하지 못했다. 따라서 #42 전체를 #45 이후에 다시 병합하는 방식은 중복 이력을 만든다.

`git merge-tree --write-tree`와 실제 로컬 병합에서 **`lib/app/guest_journey_page.dart` 한 파일**에 텍스트 충돌이 발생했다. #45의 장면 전환과 휴식 음악·자연음 선택, 서점 복귀 시 오디오 복원은 유지하고 #42의 타이머 종료 시 `setEndsAt(null)`과 기본 15분을 유지했다. `pubspec.yaml`, `pogeunmungo_app.dart`, `widget_test.dart`는 텍스트 충돌이 없었지만 의미 계약을 별도로 확인했다.

권장 순서는 **#45를 기준으로 최신 #42의 누락 커밋을 재검토해 하나의 통합 PR로 반영**하는 것이다. 이 경로를 로컬 `integration/domain-a-design-readiness`에서 검증했다. #42와 #45를 독립 PR로 순서 없이 병합하면 `_openRest`의 오디오 종료 시각과 장면 복귀 정책을 다시 충돌 해결해야 한다. 어느 원격 PR도 이 작업에서 병합하지 않았다.

## 3. 임시 통합 환경

- 격리 worktree: `/private/tmp/pogeunmungo-domain-a-design-readiness`
- 로컬 통합 HEAD: `15a265da1da0300a459af729d4607164a4861945`; 원격 push 없음.
- `flutter analyze --no-pub`: PASS.
- `flutter test --no-pub --reporter expanded`: **805 PASS / 0 FAIL / 3 SKIP**.
- `flutter build ios --simulator --debug --no-pub`: PASS.
- `git diff --check`: PASS.
- iPhone 14 Pro Simulator에서 결합 앱을 설치·기동하고 A02를 [캡처](captures/domain_a_04/A02_integrated_product_app.png)했다. **A02 실행 확인은 전체 여정 E2E 완료를 뜻하지 않는다.**

## 4. 추천 기록 서버 연동

#37은 미병합·충돌 상태다. `SupabaseRecommendationHistoryRepository` 제품 코드와 DB 마이그레이션은 중복 구현하지 않았다. 게스트 메모리 추천 기록은 유지된다. 기존 격리 #37 환경의 pgTAP 88 PASS와 추천 API 14 PASS는 이전 단계의 증거이며 이번 변경에 대한 재실행 결과가 아니다. 제품 서버 연동은 **BLOCKED**. 운영 개인정보 저장은 OFF이다.

## 5. 디자인 원본과 실제 화면

Team Handoff V2의 `Pogeunmungo_Phase03_Pilot/screens`를 원본으로 사용했다. SHA-256: A02 `4046ae0ca842e18539f753b24bacc6bffbc84782777d2dca1b4cd3a7210d2dcf`, C01 `f3e97fe5de1e0d227a3a7121c619d2b160dd4f10ac59e129c3ef8bc71a2d892b`, F01 `f8039141f71646fab7fdf54a5dd675d266f5337c610a97f8a40412d1132f19a5`. 원본 이미지와 승인 에셋은 수정하지 않았다.

| 화면 | 승인 원본 | 수정 전 | 이번 확인 / 상태 |
| --- | --- | --- | --- |
| A02 | 검수 ZIP `references/A02.png` | [기존 제품 앱](captures/domain_a_03/A02_product_app.png) | [통합 제품 앱](captures/domain_a_04/A02_integrated_product_app.png): 밝은 오버레이, 몽글 누락, 제목·버튼·여백 차이 지속. **팀원 화면, 미수정** |
| C01 | 검수 ZIP `references/C01.png` | [기존 시뮬레이터 단독 실행](captures/domain_a_02/C01_simulator_harness.png) | [이번 시뮬레이터 단독 실행](captures/domain_a_04/C01_after_simulator_harness.png): 배경 양쪽 책장, 몽글·카운터 관계, 헤더, 시트 높이, 주황 기본 버튼 개선. 원본은 목적 선택, 캡처는 첫 인사 상태여서 버튼 문구·개수는 직접 비교 불가 |
| F01 | 검수 ZIP `references/F01.png` | [기존 시뮬레이터 단독 실행](captures/domain_a_03/F01_timer_harness.png) | 이번에는 UI 수정·새 캡처 없음. 원본의 LP 선택·자연음 컨트롤과 구현 화면 사이 차이 지속. 팀원 오디오 소유 계약 필요 |

C01 변경은 `lib/features/librarian/presentation/librarian_page.dart` 한 파일이다. `BoxFit.cover` 크롭을 제거해 배경을 너비에 맞췄고 기존 몽글·카운터 독립 에셋의 배치, 헤더와 시트 비율, 선택 버튼의 색·테두리를 조정했다. 대화 상태 머신, 안전 안내, 동의, 저장, 오류 처리는 유지했다. 시뮬레이터 캡처에서 몽글과 카운터 위치는 원본에 근접하지만 원본과 픽셀 단위 동일 판정은 하지 않았다. 원본 하단의 저장 안내, 선택 단계 3개 버튼은 같은 상태에서 추가 대조가 필요하다.

### 대영이에게 전달할 계약

1. A02 `lib/features/space/presentation/entrance_screen.dart`는 팀원 소유다. 원본의 갈색 공간감·몽글 중앙 배치·주황 입장 버튼·흰 로그인 버튼을 기존 독립 에셋과 Flutter 위젯으로 복원한다. 게스트 이름/오늘의 방문객/안전 안내 기능은 유지할 배치가 필요하다. 원본에 없는 새 이미지는 만들지 않는다.
2. `lib/app/screen_hosts.dart`의 열람 책상은 `pushNamed(AppRoutes.rest)`를 호출하지만 `lib/app/pogeunmungo_app.dart`의 해당 라우트는 아직 `FeaturePlaceholder('휴식')`이다. `GuestJourneyPage._openRest`와 동일한 실제 휴식 화면에 도달하도록 공통 라우팅 계약을 합의해야 한다.
3. 로컬 통합 충돌 해결의 `_openRest`는 #45 장면 오디오, #42 타이머 종료 시각을 함께 유지한다. 타이머 일시정지·재개와 오디오 `endsAt`, 화면 이탈 시 중단·서점 복귀 정책을 팀원 오디오 PR에서 검토한다. 권리 확인 음원 외 추가 등록은 하지 않았다.

## 6. 제품 실행 및 검증 한계

이번에는 실제 결합 앱의 **A02 기동**과 C01 **독립 화면 실행**을 시뮬레이터에서 확인했다. 서점 이동→사서→추천→책장→휴식→로그인→기록→로그아웃의 실제 UI 조작 E2E는 **NOT_RUN**이다. 컴퓨터 UI 제어의 native pipe 실패를 반복하지 않았다. 저장소에는 `integration_test/`와 Xcode UI 테스트 타깃이 없고, 현재 `RunnerTests`는 단위 테스트 타깃이다. 기존 Flutter 위젯 여정 테스트는 통과했으나 실제 앱 조작을 대체하지 않는다.

직접 조작 검수 순서: 시뮬레이터에서 앱 실행 → 게스트 입장 → 몽글 접근·명시적 대화 시작 → 감정·휴식 선택 → 추천 수락·거절·재추천 → 열람 책상과 책장 → 개인 휴식 15/30/60분 타이머 시작·일시정지·재개·종료 → 로그인(합성 계정) → 기록 → 로그아웃. 각 단계에서 화면, 뒤로 가기, 재진입, 오디오 상태를 캡처한다. `AppRoutes.rest` 경로는 현재 placeholder이므로 열람 책상에서 먼저 확인해야 한다.

실제 iPhone은 연결되지 않아 Keychain, 터치, 발열, 음향, 라이프사이클은 **NOT_RUN**. 기존 로컬 Supabase 3개 Flutter 통합 PASS, pgTAP 88 PASS, Auth/Data API 71 PASS, 추천 API 14 PASS는 이전 단계 결과이며 이번 변경에는 DB·인증 코드가 없어 재실행하지 않았다. `git diff --check`와 변경 파일 검수는 PASS. 비밀 정보 신규 파일과 원본 에셋 변경은 발견하지 못했다.

## 7. 판단과 다음 단계

- **Domain A 코드**: C01 개선과 기존 기능 회귀는 VERIFIED. 추천 서버 기록은 BLOCKED.
- **#42 개별 병합**: 최신 #45와 중복 기준·충돌이 있어 단독 순차 병합 권장하지 않음. Draft 유지.
- **통합 가능성**: 로컬 결합에서 분석·테스트·iOS 빌드 PASS. 팀원 리뷰와 라우트·오디오 의미 검토가 필요.
- **시각 품질**: C01 개선, A02·F01 미완료. 전체 디자인 승인 불가.
- **운영 배포/출시**: 개인정보 보안 게이트, 실기기, E2E, #37 의존성 때문에 차단.

이 보고서의 코드 기준: #42 `ffd65f5da453615ce9db1e74ae18009f7836bdc9`, 통합 `15a265da1da0300a459af729d4607164a4861945`. 보고서 커밋과 원격 PR 최종 SHA는 검수 ZIP의 `HEAD_SHA.txt` 및 PR 본문에 기록한다.
