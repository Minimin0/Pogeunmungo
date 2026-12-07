# 06 — Release Readiness: 통합 후보 추가 검증

검증일: 2026-12-07. **판정: 로컬 통합 후보는 리뷰 가능, 최종 제품 인수·원격 병합은 보류.** [05 보고서](05_FINAL_INTEGRATION_READINESS_REPORT.md)의 코드를 재개발하지 않고 실제 제품 진입점의 게스트 여정을 확장했다. 추천 거절·재추천, 책 카드, 열람 책상, 책장 진입이 iPhone 14 Pro Simulator에서 통과했다. 로그인·개인 기록·계정 전환을 포함한 전체 E2E와 실제 iPhone 보안 검증은 아직 완료되지 않았다.

## 원격 상태 및 단일 후보

`git fetch origin --prune` 후 `origin/develop`은 `39af8e846e2add1e8f6ecc13bf1323147be0f39a`였다. #37은 OPEN/CONFLICTING (`52192ae`), #42는 Draft (`effc42b`), #43은 OPEN (`4f67436`), #44는 OPEN (`e1d5433`), #45는 OPEN (`fb4ae3b`)이다. 로컬 후보는 `integration/domain-a-design-readiness`이며 #45를 기준으로 최신 #42 누락분을 포함한다. 이전 충돌 해결의 장면별 오디오와 15/30/60분 타이머는 유지했다. 팀원 브랜치, `develop`, 원격 DB는 변경하지 않았다. 기존 미커밋 아트 작업도 건드리지 않았다.

로컬 후보를 팀원이 검토하려면 이 브랜치의 차이를 #45와 대조해 통합 PR에 반영해야 한다. 원격 push, PR 생성·수정, 병합은 이번 작업에서 수행하지 않았다. **권고:** #37의 계약 충돌과 열람 책상 라우트 소유권을 해결한 뒤 #45를 단일 통합 기준으로 리뷰한다. #42를 그대로 다시 적용하면 중복 커밋과 `guest_journey_page.dart` 재충돌 가능성이 있다.

## 신규 제품 실행 증거

기존 `integration_test/guest_product_journey_test.dart`를 확장해 게스트 입장→서점 이동→몽글 대화→감정·휴식 목적→추천→**거절/재추천**→**도서 카드**→**열람 책상**→추천 수락→휴식 타이머 시작/취소→서점 복귀→**책장**을 실제 `lib/main.dart` 앱에서 조작했다. 시뮬레이터 테스트 **1 PASS**. 화면 바이트를 가공하지 않고 [추천](captures/domain_a_06/C08_recommendation.png), [책 카드](captures/domain_a_06/D01_book_card.png), [열람 책상](captures/domain_a_06/D05_reading_desk.png), [책장](captures/domain_a_06/J01_bookshelf.png)에 보관했다. 이전 보고서의 `D01_recommendation` 이름은 화면 Registry상 잘못되었다. 추천 화면은 C08, D01은 책 카드이다.

열람 책상 **진입**은 통과했지만 열람 책상→휴식은 여전히 `AppRoutes.rest`의 `FeaturePlaceholder('휴식')`로 이어진다. `screen_hosts.dart`와 `pogeunmungo_app.dart`를 팀원 합의 없이 수정하지 않았다. 서점과 추천에서 호출하는 `_openRest`는 공유 `AudioController`와 기존 `RestTimer`를 사용한다. 열람 책상 경로도 동일한 화면·서비스 소유권과 복귀 정책을 사용해야 한다. 오디오 `endsAt` 초기화·장면 복귀 규칙은 #45와 함께 검수해야 한다.

## 추천 기록 및 디자인

#37 마이그레이션은 여전히 미병합이며 `DATABASE_CONTRACT.md`에서 develop과 충돌한다. 따라서 제품용 `SupabaseRecommendationHistoryRepository`는 **BLOCKED**로 유지했다. 미병합 스키마를 후보 브랜치에 복제하지 않았다. 게스트 메모리 이력은 유지되고 운영 개인정보 저장은 OFF이다. 격리 QA DB에 #37을 포함한 마이그레이션을 적용해 관련 pgTAP은 실행했지만, 이는 제품 Flutter Repository 검증을 뜻하지 않는다.

승인 원본 D01과 이번 제품 [D01 캡처](captures/domain_a_06/D01_book_card.png)를 비교했다. 승인 이미지에는 갈색 상단 제목 영역과 초록색 예시 책이 있으나 제품 화면은 노트북형 대체 표지, 다른 카드 비율·타이포그래피·버튼 색을 사용한다. 실제 도서 제목이 예시와 다른 것은 카탈로그 변경 사유가 아니다. **D01 시각 차이는 도서 카드 담당 대영이 리뷰 대상**이며 팀원 화면을 수정하지 않았다. C01은 이전 [동일 상태 검수](05_FINAL_INTEGRATION_READINESS_REPORT.md#5-c01-동일-상태-디자인-검수)를 유지했다. 작은 iPhone에서 안전 안내와 저장 상태의 최종 위치·접근성은 별도 실기기 확인이 필요하다. A02와 F01 오디오 UI 차이도 팀원 변경 이후 검수한다.

## 검증 결과와 한계

| 검증 | 이번 실행 결과 |
| --- | --- |
| Dart format / `flutter analyze --no-pub` | PASS / 이슈 0 |
| 전체 `flutter test --no-pub --reporter expanded` | **805 PASS / 0 FAIL / 3 SKIP**. 3개는 로컬 환경 변수 없는 기존 통합 테스트 |
| 실제 제품 시뮬레이터 `integration_test/guest_product_journey_test.dart` | 1 PASS, 로그인·기록 구간 제외 |
| 로컬 Supabase Auth 통합 | 1 PASS, 기존 제품 로컬 스택 |
| 개인 데이터·동의 Realtime Flutter 통합 | 격리 QA 스택에서 동의 Realtime 1 PASS. 개인 데이터는 1 PASS 뒤 재실행 **1 FAIL**: 중복 저장 시 `consentRequired`. 최초 시도도 같은 지점에서 FAIL. 연결/동의 재확인 시점의 간헐성 미해결 |
| 격리 QA 스택 pgTAP | 전체 87/88. 도서 책장 fixture의 전역 공개 도서 수 기대값 2와 실제 17의 충돌; Domain A 동의·보안 및 #37 추천 기록 3개 SQL 파일은 **45/45 PASS** |
| Auth/Data API 71 및 추천 API 14 | 이번 단계 NOT RUN; 기존 결과를 새 실행으로 재표기하지 않음 |
| iOS Simulator Debug Build | PASS, `build/ios/iphonesimulator/Runner.app` |
| 실제 iPhone Keychain, 세션 갱신, 계정 전환, 잔여 JWT, 오디오 청취 | NOT RUN; 실기기 미연결 |
| 승인 원본 에셋 무결성, `git diff --check`, 비밀 정보 검사 | Team Handoff V2 ZIP 압축 무결성 PASS, SHA-256 `2a83432e8b917a4e6261e5a7752745c4ed06ea65e211bcb472dff70408a71d64`; diff 검사 PASS, 변경 소스의 비밀 패턴 없음 |

pgTAP 전체 실패는 이미 시드된 도서 15권을 전역 카운트한 fixture 가정과 관련된다. 권한 우회라고 단정하지 않으며, 전체 DB 회귀 PASS도 선언하지 않는다. 개인 데이터 Flutter 통합은 중복 요청 직전 Realtime 연결 또는 동의 확인이 해제되면 원문 전송을 막는 `consentRequired`로 실패한다. **안전 차단은 유지하되**, 연결 해제의 원인과 정상 재연결 후 재시도 UX는 아직 검증되지 않았다. 이 불안정성 때문에 제품 개인정보 저장을 활성화할 수 없다. 인증·추천 기록·로그아웃·계정 전환의 **실제 제품 E2E는 NOT RUN**이다.

## 남은 작업

1. **대영이:** #37 `DATABASE_CONTRACT.md` 충돌 해결 및 병합 리뷰; 열람 책상→실제 휴식 라우트와 공유 오디오 계약; D01 책 카드, A02, F01의 승인 디자인 비교.
2. **Domain A:** #37이 develop에 들어온 뒤 서버 추천 이력 Repository를 구현하고 A/B RLS·멱등성·단회 응답·계정 전환을 실제 Flutter와 서버에서 검증한다. 개인 데이터 통합 테스트의 Realtime 연결/동의 상태 전이를 추적하고, fail closed 정책을 유지하면서 재연결·재시도를 검증한다.
3. **사용자/팀:** 단일 통합 PR 방식, 개인정보 보존·삭제 정책, 운영 저장 활성화 여부를 별도로 결정한다. 운영 Supabase에는 적용하지 않는다.
4. **실기기:** [기존 직접 검수 가이드](05_DEVICE_ACCEPTANCE_GUIDE.md)로 Keychain 저장·복원, 만료/갱신, 로그아웃 후 기존 JWT, 사용자 격리, 화면 터치·성능·청취를 합성 계정으로 검증한다.

출시 차단 요소는 #37 미병합, 열람 책상 휴식 placeholder, 통합 디자인 차이, 로그인·기록의 실제 제품 E2E, 실기기 보안·오디오 검증이다. 이번 통합 후보의 로컬 SHA는 최종 커밋 뒤 사용자 전달 메시지와 검수 자료에 기록한다.
