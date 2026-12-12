# Dart 기술 보고서

## 1. 언어 기능과 실제 소스

| Dart 개념 | 프로젝트에서의 쓰임 | 코드 |
| --- | --- | --- |
| 클래스, 캡슐화, 생성자 | 이동 상태 및 유효성 검사, 시간·좌표 모델 | [SpaceMovement](../lib/features/space/domain/space_movement.dart) |
| 상속, 인터페이스 | ChangeNotifier, 추상 AudioPort, Repository 계약 | [AudioController](../lib/features/audio/domain/audio_controller.dart) · [BookshelfRepository](../lib/features/bookshelf/domain/bookshelf_repository.dart) |
| Generic / sealed / final class | 타입 안전한 성공과 실패 구분 | [Result](../lib/shared/result/result.dart) |
| Enum / record / switch 패턴 | 가능한 대화 상태와 이벤트 전이 정의 | [DialogueMachine](../lib/features/librarian/domain/dialogue_machine.dart) |
| Null safety | 선택 장르, 타이머 종료 시각, 실패 및 빈 값 처리 | [추천 엔진](../lib/features/recommendation/domain/recommendation_engine.dart) · [타이머](../lib/features/rest/domain/rest_timer.dart) |
| List / Set / Map | 도서 후보·제외 목록·채널별 비동기 작업 | [추천 엔진](../lib/features/recommendation/domain/recommendation_engine.dart) · [오디오](../lib/features/audio/domain/audio_controller.dart) |
| Future / async / await / Stream | 오디오 제어, 인증 및 사용자 변경·동의 감지 | [오디오](../lib/features/audio/domain/audio_controller.dart) · [개인정보 Repository](../lib/features/settings/data/supabase_private_data_repository.dart) |
| 함수 주입 / 의존성 주입 | 테스트 가능한 시계, 데이터 및 오디오 구현 교체 | [RestTimer](../lib/features/rest/domain/rest_timer.dart) · [AppServices](../lib/app/app_services.dart) |

## 2. 핵심 알고리즘 A: 시간 기반 이동과 충돌

[SpaceMovement.advance](../lib/features/space/domain/space_movement.dart)는 유한한 입력과 양의 프레임 시간을 검사합니다. 입력 벡터를 정규화하고 속도와 프레임 시간으로 이동량을 계산합니다. 프레임 시간은 최대 0.1초로 제한하며, 긴 이동을 충돌 반경의 1/4 이하 보폭으로 나누어 장애물 관통을 방지합니다. 발 중심 원과 사각형 장애물의 최단 거리를 검사하고 겹치면 법선 방향으로 밀어냅니다. 바닥 터치 이동은 도착 또는 진행 불가 시 종료합니다. 경로 탐색 알고리즘은 아닙니다.

[이동 테스트](../test/features/space/space_movement_test.dart) · [걷기 영역](../test/features/space/space_walk_area_test.dart)

## 3. 핵심 알고리즘 B: 카메라 좌표 변환

[WorldViewport](../lib/features/space/domain/world_viewport.dart)는 가로/세로 맞춤 비율 중 작은 값을 선택하고 zoom을 적용합니다. 화면 좌표 = 월드 좌표 × scale + offset이며 역변환은 (화면 좌표 - offset) / scale입니다. 캐릭터를 anchor 근처에 배치하되 offset을 경계 안으로 제한하여 월드 바깥이 노출되는 것을 방지합니다.

[좌표 변환 테스트](../test/features/space/world_viewport_test.dart)

## 4. 핵심 알고리즘 C: 상태 머신과 도서 추천

[DialogueMachine](../lib/features/librarian/domain/dialogue_machine.dart)는 (현재 상태, 이벤트) record에 대한 switch 패턴으로 허용 전이를 정의합니다. 잘못된 입력·전이는 거부하며 빠른 추천은 장르 선택을 생략합니다. 안전 안내와 종료를 별도 상태로 관리합니다.

[RecommendationEngine](../lib/features/recommendation/domain/recommendation_engine.dart)은 카탈로그 버전을 확인하고 추천 가능 여부 및 제외 ID를 필터링합니다. 각 도서의 감정/휴식 목적 일치 수(0~2)를 계산하고 0점 후보를 제외합니다. 동점일 때만 선택 장르 일치를 우선하며, 장르가 없을 때 기존 순서를 유지합니다. 최고 적합 후보를 찾으면 조기 종료할 수 있어 후보 수 n에 대한 최악 시간복잡도는 O(n)입니다. 장르는 현재 추천에서만 사용합니다. 추천은 외부 생성형 AI가 아닌 규칙 기반입니다.

[상태 머신 테스트](../test/features/librarian/dialogue_machine_test.dart) · [추천 테스트](../test/features/recommendation/recommendation_engine_test.dart)

## 5. 핵심 구현 D: 비동기 오디오와 타이머

[AudioController](../lib/features/audio/domain/audio_controller.dart)는 채널별 Future 작업과 오류 상태를 관리하고, [RestTimer](../lib/features/rest/domain/rest_timer.dart)는 절대 종료 시각과 현재 시각의 차이로 남은 시간을 계산합니다. 일시정지와 재개 시 상태를 갱신하고, 종료 이벤트 호출 전 종료 시각을 비워 중복 종료를 방지합니다. 시계를 생성자에서 주입하므로 테스트에서 시간 경과를 제어할 수 있습니다.

[오디오 테스트](../test/features/audio/audio_controller_test.dart) · [타이머 테스트](../test/features/rest/rest_timer_test.dart)

## 6. 오류 처리와 데이터 모델

[Result<T>](../lib/shared/result/result.dart)는 sealed class 기반 Success<T>/Failure<T>로 호출 결과를 표현합니다. Repository와 도메인 로직은 [DomainFailure](../lib/shared/result/domain_failure.dart)를 공유합니다. [Book](../lib/shared/catalog/book.dart) 및 [Validators](../lib/shared/catalog/validators.dart)는 데이터 계약을 정의합니다.

이 구조는 UI를 실행하지 않고도 핵심 로직의 정상 입력, 오류, 경계 조건을 테스트할 수 있게 합니다.
