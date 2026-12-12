# 포근문고 · Pogeunmungo

> 마음이 지친 날, 책 한 권이 먼저 다가오는 곳.

**앱프로그래밍 기말 프로젝트 | Flutter · Dart | iOS 우선 | v0.1.0+1**

포근문고는 2.5D 감성 서점에서 캐릭터를 움직이고, 몽글 사서와 대화하며, 자신의 감정과 휴식 목적에 맞는 책 한 권을 추천받는 앱입니다. 개인 책장, 열람 공간, LP 음악과 자연음 휴식을 하나의 사용자 여정으로 연결합니다.

## 1. 실행 화면

<table>
<tr><th>서점 입장</th><th>도서 카드</th><th>나만의 방</th></tr>
<tr>
<td align="center"><img src="docs/engineering/captures/domain_b_07/A02_after_iphone17pro.png" width="210" alt="서점 입장 시뮬레이터 캡처"></td>
<td align="center"><img src="docs/engineering/captures/domain_b_07/D01_after_iphone17pro.png" width="210" alt="도서 카드 시뮬레이터 캡처"></td>
<td align="center"><img src="docs/engineering/captures/domain_b_08/F01_after_iphone17pro.png" width="210" alt="나만의 방 시뮬레이터 캡처"></td>
</tr>
</table>

위 화면은 저장소에 기록된 **개발 단계의 실제 iOS 시뮬레이터 캡처**입니다. 최종 HEAD의 신규 캡처는 아니며, 이후 UI 개선은 [PR #49](https://github.com/Minimin0/Pogeunmungo/pull/49), [#51](https://github.com/Minimin0/Pogeunmungo/pull/51), [#52](https://github.com/Minimin0/Pogeunmungo/pull/52)에서 확인할 수 있습니다. [전체 캡처](docs/engineering/captures/) · [승인 디자인 및 화면 명세](docs/design/README.md)

## 2. 핵심 기능 및 구현 근거

| 기능 | Flutter / Dart 구현 | 소스코드 |
| --- | --- | --- |
| 2.5D 서점 | Stack, Positioned, LayoutBuilder, Ticker를 이용한 공간 렌더링 | [SpaceView](lib/features/space/presentation/space_view.dart) |
| 캐릭터 이동 | 8방향 입력, 벡터 정규화, 시간 기반 이동, 충돌 및 벽 미끄러짐 | [SpaceMovement](lib/features/space/domain/space_movement.dart) |
| 추적 카메라 | 화면-월드 양방향 좌표 변환, 균일 배율 및 경계 제한 | [WorldViewport](lib/features/space/domain/world_viewport.dart) |
| 몽글 사서 | Enum 및 Dart record/switch 패턴 매칭 기반 대화 상태 머신 | [DialogueMachine](lib/features/librarian/domain/dialogue_machine.dart) |
| 도서 추천 | 검수 도서 15권에서 감정·휴식 목적 우선, 장르 동점 비교 | [RecommendationEngine](lib/features/recommendation/domain/recommendation_engine.dart) |
| 책 검색·보관 | 번들 JSON 카탈로그, 도서 카드, 세션 메모리 책장 | [Catalog](lib/features/catalog/) · [Bookshelf](lib/features/bookshelf/) |
| LP·자연음 휴식 | 멀티채널 비동기 오디오, 절대 종료 시각 타이머, 페이드아웃 | [AudioController](lib/features/audio/domain/audio_controller.dart) · [RestTimer](lib/features/rest/domain/rest_timer.dart) |
| 개인정보 보호 | Supabase Auth, iOS Keychain, RLS, 저장 동의 및 철회 | [Bootstrap](lib/app/bootstrap.dart) · [DB](supabase/migrations/) |

**기술적으로 중점 확인할 부분:** 별도 게임 엔진 없이 구현한 공간 이동/충돌·카메라, Dart 상태 머신과 추천 알고리즘, 제네릭 결과 타입, 비동기 오디오 제어, 단위·위젯·통합 테스트입니다.

## 3. 사용자 여정

서점 입장 → 캐릭터 탐색 → 몽글 사서 대화 → 감정·휴식 목적 선택 → 선택형 장르 질문 → 한 권 추천 → 책 카드/책장 또는 휴식 공간.

게스트 이용이 가능하며 빠른 추천은 장르 질문을 생략합니다. 함께 듣는 방은 가상 참여자 기반 시연 기능입니다. 실제 이용자 간 실시간 연결 또는 음악 동기화를 제공하지 않습니다.

[앱 진입점](lib/main.dart) → [Bootstrap](lib/app/bootstrap.dart) → [PogeunmungoApp](lib/app/pogeunmungo_app.dart) → [GuestJourneyPage](lib/app/guest_journey_page.dart)

## 4. 기술 스택 및 구조

| 구분 | 기술 |
| --- | --- |
| 앱 | Flutter 3.47.2 / Dart 3.13.2 (개발 검증 환경) |
| 상태 및 UI | StatefulWidget, ChangeNotifier, Navigator, Material |
| 오디오 | just_audio 0.10.6, audio_session 0.2.4 |
| 인증·DB | supabase_flutter 2.18.3, PostgreSQL, RLS |
| 검증 | flutter_lints, flutter_test, integration_test, pgTAP |

```text
lib/
  app/          앱 진입점, 테마, 라우팅, 서비스 조립
  features/     12개 기능별 모듈 (presentation/domain/data)
  shared/       공통 모델, 결과 타입, 에셋 및 계약
  poc/          초기 기술 검증 코드 (제품 진입점과 구분)
assets/         이미지, 음악, 효과음, 검수 도서 JSON
ios/            iOS 네이티브 설정
supabase/       마이그레이션, 시드 및 DB 테스트
test/           단위 및 위젯 테스트
integration_test/  제품 여정 통합 테스트
docs/           설계·개발·검증 기록
```

[의존성 명세](pubspec.yaml) · [아키텍처](docs/ARCHITECTURE.md)

## 5. 실행 방법

macOS와 Xcode, Flutter SDK가 필요합니다. 개발 환경은 Flutter 3.47.2 / Dart 3.13.2이며 iOS 시뮬레이터를 우선 사용합니다.

```bash
git clone https://github.com/Minimin0/Pogeunmungo.git
cd Pogeunmungo
git switch main
flutter --version
flutter doctor -v
flutter pub get
open -a Simulator
flutter devices
flutter run -d <simulator-device-id>
```

기본 실행은 별도 API 키나 서버 없이 게스트 여정을 이용할 수 있습니다. 로그인 및 로컬 서버 저장을 시연하려면 별도의 로컬 Supabase 환경이 필요합니다. 실제 키나 개인정보는 커밋하지 않습니다.

[실행·검증 상세 가이드](docs/SUBMISSION_RUN_GUIDE.md)

## 6. 테스트 및 검증 기록

최종 제품 코드 기준: [PR #52](https://github.com/Minimin0/Pogeunmungo/pull/52) · [제품 통합 PR #53](https://github.com/Minimin0/Pogeunmungo/pull/53).

| 항목 | 기록된 결과 |
| --- | --- |
| Flutter Analyze | PASS (0 issue) |
| Flutter Test | 849 PASS / 0 FAIL / 4 SKIP |
| iOS 시뮬레이터 Debug Build | PASS |
| 일반·빠른 추천 E2E | 2 PASS |
| 로컬 pgTAP | 89/89 PASS |
| Auth/Data API / 추천 기록 API | 71/71 / 17/17 PASS |
| 실제 iPhone 및 운영 서버 | NOT RUN |

위 수치는 기존 개발 PR의 검증 기록이며 문서 정비 시 새로 실행한 수치가 아닙니다. DB/API 및 인증 E2E는 마지막 UI 전용 수정 이전 결과입니다. 로컬 환경이 필요한 테스트 4건은 기본 테스트에서 건너뜁니다. [검증 상세 및 재현 범위](docs/FINAL_TEST_REPORT.md)

## 7. 팀원과 개발 기여

| 담당 | 주요 작업 |
| --- | --- |
| 최민 (Domain A / 통합) | 인증·보안, 사서 대화, 추천 엔진, 개인정보, 추천 기록 제품 연동, 휴식 타이머 기반, 통합 및 UI 개선 |
| 노대영 (Domain B) | 공간·이동·카메라, 도서 탐색·책장·검수 카탈로그, 도서/책장/추천 기록 DB, 오디오·휴식 공간·시간대 연출 |

두 팀원 모두 Flutter/Dart와 백엔드 작업에 참여했습니다. 공통 기능은 공동 개발 영역으로 구분합니다. [PR 기반 기여도 상세](docs/TEAM_CONTRIBUTIONS.md)

## 8. 기술 평가 자료

| 문서 | 확인할 내용 |
| --- | --- |
| [Flutter 기술 보고서](docs/FLUTTER_TECHNICAL_REPORT.md) | 위젯 조합, 레이아웃, 상태 관리, 생명주기, 애니메이션 |
| [Dart 기술 보고서](docs/DART_TECHNICAL_REPORT.md) | 객체지향, 제네릭, 패턴 매칭, 알고리즘, 비동기 |
| [아키텍처](docs/ARCHITECTURE.md) | 계층 설계, 데이터 흐름, 구현 범위 및 한계 |
| [최종 테스트 보고서](docs/FINAL_TEST_REPORT.md) | 테스트 근거, 재현 명령, 미검증 항목 |
| [팀원 기여도](docs/TEAM_CONTRIBUTIONS.md) | 역할별 코드 및 PR |
| [실행 가이드](docs/SUBMISSION_RUN_GUIDE.md) | 게스트 실행과 선택적 로컬 인증 시연 |

## 9. 제출 범위와 제한

이 저장소는 학기 프로젝트 MVP입니다. 추천은 규칙 기반이며 외부 생성형 AI가 책을 선정하지 않습니다. 책장은 현재 세션 메모리 기반이고, 개인정보와 추천 기록의 서버 저장은 명시적으로 구성한 로컬 Supabase에서만 활성화됩니다. 실제 iPhone, 운영 서버, 배포용 Archive는 검증하지 않았습니다. 음원·일부 이미지 사용 권리 및 실제 청취 검증은 추가 확인이 필요합니다.

[음원 권리 기록](docs/engineering/AUDIO_LICENSES.md) · [도서 검수](docs/engineering/BOOK_REVIEW_REPORT.md) · [개발 이력](docs/engineering/) · [기획 명세](docs/PRODUCT_SPEC_V2.md)

기존 단계별 보고서는 당시 상태를 보존한 개발 이력입니다. 최신 제품 상태는 이 README 및 최종 평가 자료를 기준으로 확인해 주세요.
