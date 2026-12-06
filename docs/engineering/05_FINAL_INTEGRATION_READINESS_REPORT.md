# 05 — Final Integration Readiness & Product Acceptance

검증일: 2026-12-06. **최종 판정: 통합 후보 검수 가능 / 제품 최종 인수 불가.** 실제 iOS 시뮬레이터의 제품 진입점에서 게스트 입장→서점 이동→몽글→추천 수락→휴식 타이머→서점 복귀를 자동 조작해 1 PASS를 확보했다. C01은 승인 원본과 같은 **목적 선택 단계**를 제품 앱에서 캡처했다. 열람 책상의 휴식 라우트, #37 추천 이력 DB, A02/F01 디자인 차이, 로그인·기록의 기기 E2E와 실기기 보안 검증은 남아 있다.

## 1. 최신 기준과 PR

| 대상 | 2026-12-06 확인 결과 |
| --- | --- |
| `origin/develop` | `39af8e846e2add1e8f6ecc13bf1323147be0f39a` |
| #37 추천 이력 DB | OPEN / CONFLICTING / `52192ae3018fb9282a5e21050536c7afbbb9219a` |
| #42 Domain A | OPEN / Draft / `effc42bf2bfe46a34a464feba09cb7f2c2827c24`; C01 동일 상태 문구·저장 상태 추가 |
| #43 오디오 | OPEN / `4f67436ed51d430014a1e8e6f4e4eda8ee80e152` |
| #44 공간 | OPEN / `e1d5433034cc823f5e3fed8a9f889d6421301cd0` |
| #45 통합 | OPEN / `fb4ae3b855a03a822c2d89271c8035531439ac8d`; 원격 변경 없음 |

기존 01~04 보고서와 기획·보안·DB 계약, Team Handoff V2 원본을 확인했다. 원래 `/Users/choimin/Desktop/Pogeunmungo`의 미커밋 아트 작업은 보존했다. #45의 공통 기준은 #42의 `daa5b27239e34e4ad09aa7d542951d7c8863d047`까지이며, 뒤의 Domain A 커밋은 #45에 없다. 동일 변경을 재적용하지 않았다.

## 2. 단일 통합 후보와 충돌

- 로컬 worktree: `/private/tmp/pogeunmungo-domain-a-design-readiness`
- 로컬 브랜치: `integration/domain-a-design-readiness`
- 실제 코드·기기 테스트 커밋: `8dea6b4ad92f402eb400da55994f3722096c6c8b` (보고서 커밋 전)
- 원격 push/PR 생성/병합: **하지 않음**

#45 위에 #42의 누락 변경을 결합했다. 텍스트 충돌은 `lib/app/guest_journey_page.dart` 한 곳이었다. 해결 내용은 #45의 장면별 오디오 전환·음악/자연음 선택·서점 복귀 시 오디오 복원과 #42의 15/30/60분 타이머·일시정지/재개/취소·타이머 종료 시 `audio.setEndsAt(null)`을 모두 보존한다. `AppServices`의 중앙 `AudioController`를 화면에 전달하는 경로도 유지했다. 그 밖의 공통 파일은 텍스트 충돌이 없었으나 `AppRoutes.rest`의 의미 충돌은 아래에 남는다.

**병합 권고:** #45를 한 통합 기준으로 삼고 이 로컬 후보의 누락 변경과 테스트를 대영이 리뷰 후 반영한다. #42를 독립적으로 먼저 병합하고 #45를 그대로 병합하는 방식은 중복 이력·`_openRest` 재충돌 위험이 있다. #42는 Draft 유지, #45는 팀원 소유로 원격 수정하지 않았다. 로컬 후보 자체는 테스트 가능하지만 원격 병합 승인 근거는 아직 부족하다.

## 3. #37 추천 기록 의존성

#37은 아직 미병합이다. `git merge-tree --write-tree`에서 충돌 파일은 `docs/engineering/DATABASE_CONTRACT.md`이며, 미병합 SQL은 `supabase/migrations/20261205110000_domain_b_recommendation_history.sql`이다. SQL은 `public.books`와 `private.active_session()`에 의존하고, `request_id` 멱등성·도서/버전 검증·단회 응답·소유자 RLS를 정의한다. 팀원이 문서 충돌을 해결하고 스키마를 develop에 통합한 뒤, Domain A의 실제 `SupabaseRecommendationHistoryRepository`를 구현해야 한다.

이번 후보에는 중복 테이블·RPC·제품 Repository를 만들지 않았다. 게스트 메모리 추천 이력은 유지된다. 사용자별 서버 저장·조회·RLS·활성 세션·계정 전환·네트워크 복구의 **Flutter–Supabase 제품 연동은 BLOCKED**이다. 이전 격리 환경의 pgTAP 88 PASS·추천 API 14 PASS는 이번 후보에서 재실행하지 않았다. 운영 개인정보 저장은 OFF이다.

## 4. 휴식 라우트와 오디오

서점 및 추천 화면은 `GuestJourneyPage._openRest`로 같은 `RestPage`에 들어간다. 화면은 공유 `AudioController`를 받고, 타이머 종료 시 음악·자연음을 멈추고 종료 시각을 지운다. 휴식 종료 뒤 장면 복귀는 #45의 `_routeGone` 순서를 유지한다. 기기 E2E는 추천→휴식 타이머 시작·취소→서점 복귀를 통과했다.

열람 책상은 `screen_hosts.dart`에서 `pushNamed(AppRoutes.rest)`를 사용하지만 `pogeunmungo_app.dart`의 등록 화면은 여전히 `FeaturePlaceholder('휴식')`이다. 따라서 **열람 책상→실제 휴식은 실패**한다. 공통 라우트와 팀원 소유 화면의 수정은 합의 전까지 적용하지 않았다. 동일 `AudioController` 소유권, 한 번만 생성되는 `RestTimer`, 타이머 일시정지 시 오디오 `endsAt` 의미를 팀원 오디오 PR에서 확인해야 한다. 새 음원은 추가하지 않았다.

## 5. C01 동일 상태 디자인 검수

승인 원본 `references/C01.png`과 실제 제품 앱의 [C01 목적 선택 캡처](captures/domain_a_05/C01_purpose.png)를 같은 단계로 비교했다. 이전 04 단계의 C01 단독 화면 캡처와 달리 이번 캡처는 **앱 진입→공간 이동→몽글 접근을 거친 제품 화면**이다. 텍스트 애니메이션이 끝난 프레임에서 검수했다.

- 몽글 얼굴·몸통과 카운터의 상대 위치, 양쪽 창문·책장, 카운터 상단, 패널 시작점과 세 선택 버튼의 세로 위치는 원본에 근접한다.
- 상단 헤더·닫기·안전 안내 버튼, `몽글 사서`/저장 상태, 두 줄 안내 문구와 보조 문구를 원본 구조에 맞췄다. 작은 iPhone의 스크롤 가능성은 기존 위젯 테스트를 유지했다.
- 차이: 제품 계약의 버튼 문구(`이야기 나누기`, `책 한 권 만나기`, `말하지 않고 쉬기`)는 승인 이미지의 세부 문구와 다르다. 기존 유저플로우 문구를 일방 변경하지 않았다. 안전 안내·대화 종료 조작은 원본의 하단 저장 안내와 배치가 다르다. 픽셀 단위 최종 승인 전 담당자 UX 리뷰가 필요하다.
- 안전 안내, 대화 저장 동의, 대화 종료, 오류 처리와 몽글 상태 머신은 유지했다. C01 목적 선택 문구와 저장 상태 표시는 #42에 반영했다.

A02의 [제품 캡처](captures/domain_a_05/A02.png)는 여전히 밝은 오버레이·몽글 누락·버튼 및 여백 차이가 있다. 팀원 소유 화면이라 수정하지 않았다. F01의 [제품 캡처](captures/domain_a_05/F01_rest.png)는 실제 휴식 진입 결과이나 승인 원본의 LP 선택·자연음 조작과 배치 차이가 남는다. 오디오 UI는 팀원 소유다. 추천 [제품 캡처](captures/domain_a_05/D01_recommendation.png)도 확보했다. 캡처·승인 원본의 픽셀은 편집하지 않았다.

## 6. 실제 제품 QA 범위

`integration_test/guest_product_journey_test.dart`는 Flutter SDK의 `integration_test`를 개발 의존성으로 사용해 **실제 `lib/main.dart`**에서 앱을 시작한다. iPhone 14 Pro Simulator에서 게스트 입장→서점 공간→캐릭터 바닥 이동→몽글 접근·대화→감정·휴식 목적 선택→도서 한 권→수락→휴식→타이머 시작·취소→서점 복귀를 조작하여 **1 PASS**. 네 화면의 이미지 바이트는 기기에서 얻어 그대로 보관했다. 테스트 도중 추천 수락 Snackbar가 휴식 타이머를 가리는 동안에는 Snackbar 종료 후 버튼을 눌렀다.

**전체 요청 여정은 PARTIAL.** 거절·재추천, 책장·열람 책상, 로그인·기록·로그아웃은 이 기기 테스트에 포함되지 않았다. 기존 Flutter 위젯 테스트가 일부를 검증하더라도 기기 E2E 완료로 합산하지 않는다. 저장소 밖의 운영 개인정보나 원격 DB에는 접근하지 않았다. 실제 iPhone은 연결되어 있지 않아 Keychain, 세션 갱신, 계정 전환, 오디오 청취, 인터럽트·발열은 **NOT_RUN**.

## 7. 최종 검증 근거

| 검증 | 결과 |
| --- | --- |
| `dart format --output=none --set-exit-if-changed` | PASS, 변경 0 |
| `flutter analyze --no-pub` | PASS, 이슈 0 |
| `flutter test --no-pub --reporter expanded` | **805 PASS / 0 FAIL / 3 SKIP** |
| `flutter test --no-uninstall -d A97DF507-2F9A-41DC-998D-09D336754613 integration_test/guest_product_journey_test.dart` | **기기 1 PASS**; 전체 사용자 여정 아님 |
| `flutter build ios --simulator --debug --no-pub` | PASS |
| `git diff --check` | PASS |
| Team Handoff V2 ZIP 및 A02/C01/F01 SHA 비교 | PASS; 원본·에셋 수정 없음 |
| 새 파일·비밀 정보 검사 | PASS; 실제 키·토큰 추가 없음 |
| 로컬 Supabase/pgTAP/API | **NOT_RUN**; 이번 후보에 DB 변경 없음, #37 미병합 |
| 실제 iPhone | **NOT_RUN**; 연결 장치 모두 simulated |

Skip 3개는 `LOCAL_SUPABASE_URL`/`LOCAL_SUPABASE_KEY`가 없는 경우의 기존 Auth·개인정보·동의 Realtime 로컬 통합 테스트다. 이전 단계의 별도 3 PASS를 이번 결과로 재표기하지 않는다. 외부 패키지를 새로 선택하지 않았고 `integration_test`는 설치된 Flutter SDK에서 왔다. `pubspec.lock`의 간접 테스트 의존성 추가는 통합 PR에서 공통 파일 리뷰가 필요하다.

## 8. 남은 작업과 사용자 결정

1. **대영이:** #37의 DB 계약 문서 충돌 해결과 PR 리뷰, #45 통합 후보 검토, 열람 책상 `AppRoutes.rest` 실제 화면 연결, A02와 F01 승인 디자인 차이 수정. 장면 오디오 `endsAt`·복귀 정책을 함께 확인한다.
2. **Domain A:** #37 병합 뒤 서버 추천 이력 Repository와 실제 A/B 세션·RLS 통합 테스트. 승인 디자인의 C01 버튼 문구와 안전·종료 조작 배치는 공동 UX 검수 결과를 반영한다.
3. **사용자 결정:** #42/#45의 단일 통합 PR 채택과 병합 순서, C01 버튼 문구의 디자인/기획 우선순위, 개인정보 보존·삭제 정책 및 운영 저장 활성화. 이번 작업은 어떤 정책도 승인 완료로 표시하지 않는다.
4. **출시 차단:** #37, 열람 책상 휴식 경로, A02/F01 시각 검수, 로그인·기록 포함 전체 기기 E2E, 실제 iPhone Keychain·오디오·보안 검증.

권장 상태는 **로컬 통합 후보를 팀 리뷰에 제시하고 원격 병합을 보류**하는 것이다. [직접 실행 명령·체크리스트](05_DEVICE_ACCEPTANCE_GUIDE.md)를 사용해 시뮬레이터와 실기기 검수를 이어간다. 보고서 커밋 이후 최종 로컬 SHA는 검수 ZIP의 `HEAD_SHA.txt`에 기록한다.
