# Flutter 기술 보고서

기준: 최종 제품 코드 [#52](https://github.com/Minimin0/Pogeunmungo/pull/52) 및 main 통합 [#53](https://github.com/Minimin0/Pogeunmungo/pull/53). Flutter 3.47.2 / Dart 3.13.2 개발 환경. 아래는 실제 코드와 테스트를 연결한 검토 가이드이며 신규 실행 결과는 아닙니다.

## 1. 위젯 기반 2.5D 공간

[SpaceView](../lib/features/space/presentation/space_view.dart)는 StatefulWidget과 State를 사용합니다. LayoutBuilder에서 화면 제약을 읽어 월드 좌표계를 맞추고, Stack과 Positioned로 배경·캐릭터·객체·메뉴를 배치합니다. GestureDetector와 [VirtualJoystick](../lib/features/space/presentation/virtual_joystick.dart)가 터치 입력을 받습니다.

SingleTickerProviderStateMixin과 Ticker로 프레임 시간을 전달하며, [SpaceViewModel](../lib/features/space/presentation/space_view_model.dart)은 ChangeNotifier 기반으로 변경을 알립니다. 화면·앱 비활성화, TickerMode, dispose에서 입력과 갱신 자원을 관리합니다. 2.5D는 실제 3D 엔진이 아닌 2D 레이어, 깊이/크기 및 카메라 표현입니다.

- 화면 코드: [SpaceView](../lib/features/space/presentation/space_view.dart)
- 좌표/카메라: [WorldViewport](../lib/features/space/domain/world_viewport.dart)
- 이동 상태: [SpaceViewModel](../lib/features/space/presentation/space_view_model.dart)
- 검증: [카메라 위젯 테스트](../test/features/space/space_view_camera_test.dart), [이동 모델](../test/features/space/space_view_model_motion_test.dart), [조이스틱](../test/features/space/virtual_joystick_test.dart)

## 2. 화면 상태와 생명주기

| Flutter 구성 | 사용 이유 / 구현 근거 |
| --- | --- |
| MaterialApp, Theme | 공통 테마, 앱 진입 및 라우트 구성 — [앱](../lib/app/pogeunmungo_app.dart) |
| StatefulWidget / setState | 서점 입장, 메뉴, 일시적 화면 상태 — [사용자 여정](../lib/app/guest_journey_page.dart) |
| ChangeNotifier | 화면 상태와 이동·오디오·타이머 로직 분리 — [공간 모델](../lib/features/space/presentation/space_view_model.dart), [오디오](../lib/features/audio/domain/audio_controller.dart) |
| Navigator | 서점에서 사서·추천·책 카드·휴식 화면 연결 — [사용자 여정](../lib/app/guest_journey_page.dart) |
| SafeArea / MediaQuery | 화면 영역 및 동작 줄이기 설정 고려 — [사용자 여정](../lib/app/guest_journey_page.dart) |
| WidgetsBindingObserver | 앱 활성화/비활성화에 따른 공간 입력 관리 — [SpaceView](../lib/features/space/presentation/space_view.dart) |
| Ticker / Timer | 캐릭터 갱신 및 몽글 눈 깜빡임 — [SpaceView](../lib/features/space/presentation/space_view.dart), [몽글 애니메이션](../lib/features/librarian/presentation/mongle_animation.dart) |
| pubspec / rootBundle | PNG·WAV·JSON 번들 및 공통 카탈로그 로딩 — [pubspec](../pubspec.yaml), [AppServices](../lib/app/app_services.dart) |

## 3. 실제 사용자 여정

앱의 home은 GuestJourneyPage입니다. 상호작용 ID에 따라 사서 또는 휴식 공간으로 이동하고, 사서 대화의 완료 이벤트에서 추천 페이지를 구성합니다. 일부 이름 기반 라우트는 초기 placeholder가 남아 있으므로 실제 시연 경로는 GuestJourneyPage를 따릅니다. 로그인은 명시적인 Supabase 설정이 있어야 활성화됩니다.

[제품 여정 E2E](../integration_test/guest_product_journey_test.dart)는 게스트 추천 흐름을 확인하며, [추천 접근성 테스트](../test/features/recommendation/recommendation_accessibility_test.dart)는 작은 화면/큰 글자 조건에서 레이아웃을 검토합니다.

## 4. 오디오와 iOS 통합

just_audio와 audio_session을 활용하되 앱은 공통 AudioController를 통해 채널별 재생 상태를 관리합니다. 장면별 BGM, 효과음, LP·자연음, 수면 타이머와 10초 페이드아웃을 연결합니다. 백그라운드 재생은 코드와 iOS 설정이 존재하지만 실제 기기에서 아직 검증하지 않았습니다.

[오디오 인터페이스](../lib/features/audio/domain/audio_controller.dart) · [재생 어댑터](../lib/features/audio/data/just_audio_port.dart) · [나만의 방](../lib/features/rest/presentation/my_room_page.dart) · [PR #50](https://github.com/Minimin0/Pogeunmungo/pull/50)

## 5. 교수자 검토 순서

1. [SpaceView](../lib/features/space/presentation/space_view.dart) — 복합 위젯과 프레임 갱신.
2. [GuestJourneyPage](../lib/app/guest_journey_page.dart) — 사용자 여정과 화면 생명주기.
3. [SpaceViewModel](../lib/features/space/presentation/space_view_model.dart) — 상태 관리.
4. [추천 접근성 테스트](../test/features/recommendation/recommendation_accessibility_test.dart) 및 [제품 E2E](../integration_test/guest_product_journey_test.dart) — UI 검증.

개선 과제: 화면 구성 파일의 책임을 추가로 분리하고 실제 기기의 프레임 성능·오디오·접근성을 검증할 필요가 있습니다. 이번 제출은 기존 제품 코드를 변경하지 않습니다.
