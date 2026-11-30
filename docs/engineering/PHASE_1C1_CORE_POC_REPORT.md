# Phase 1-C1 · Core Flutter & Dart POC

검증일: 2026-11-30 · 브랜치: `feature/foundation` · SDK: Flutter 3.47.2 / Dart 3.13.2 · iOS: Xcode 27.2, iPhone 17 Pro Simulator / iOS 26.5

## 1. Executive Summary

Foundation 체크포인트를 검증·로컬 커밋한 뒤 POC-01 공간 이동과 POC-04 순수 Dart 추천 엔진을 독립 코드로 구현했다. 기본 앱은 POC 화면이나 가상 도서를 참조하지 않는다. 실제 제품 수준의 2.5D 성능, 실기기 조작감, 도서 품질은 이 결과로 확정하지 않는다.

## 2. Foundation 체크포인트 커밋 SHA

`48e4fff885b8796f8447b666ef77b4b3e74fe1e1` — `feat: establish iOS application foundation`

커밋 전 `feature/foundation`과 미추적 파일 64개를 검토했다. 수정된 Phase 0·1-A·1-B 문서, Flutter 기본 프로젝트, 테스트와 스크린샷은 앞선 단계의 출처와 일치했다. `pubspec.lock`은 Git 추적 대상이며 실제 커밋에 포함됐다. `.DS_Store`, 빌드 앱, 생성 xcconfig는 제외됐다. 소스·설정에서 토큰, 개인 서명 자산, 관리자 키 파일을 발견하지 못했다. unstaged·staged diff를 확인하고 Foundation의 명시 파일만 스테이징했다. `git diff --cached --check`, Dart format, `flutter analyze`, `flutter test`가 통과한 뒤 **유일한 이번 단계 커밋**을 생성했다. push·merge는 하지 않았다.

## 3. 실제 구현 내역

- `lib/poc/main.dart`를 별도 Flutter 진입점으로 추가했다. `flutter run -t lib/poc/main.dart -d 391C5C0B-7F29-4F7E-BAFA-A6EA9FCBECCD`로만 공간 POC를 연다.
- `lib/poc/space/`에 검증용 공간 모델과 도형 화면을 추가했다. 배경·가구·캐릭터는 별도 Flutter 위젯 레이어다. 최종 이미지나 아트 에셋은 없다.
- `lib/poc/recommendation/`에 UI·네트워크 의존성이 없는 순수 Dart 추천 엔진을 추가했다. `test/poc/`의 `V-A` 등은 **테스트용 가상 도서**이며 실제 검수 카탈로그가 아니다.
- 제품 `lib/main.dart`, `lib/app/`, Foundation 라우트, `pubspec.yaml`, iOS 설정은 수정하지 않았다. 기본 제품 빌드에는 POC 진입점·도서 fixture가 연결되지 않는다.

## 4. POC-01 구조 및 알고리즘

`SpaceModel`은 0~1 정규화 좌표, 캐릭터 반경·속도, 장애물 사각형, 접근 지점을 가진다. 입력 벡터 길이가 1을 넘으면 정규화하므로 대각선 속도가 증가하지 않는다. 이동 거리는 `speed × elapsed seconds`로 계산하며 프레임 횟수에 직접 의존하지 않는다. 빠른 이동은 캐릭터 반경 이하의 보폭으로 나눠 각 X/Y 축을 검사해 장애물 관통을 막고 벽을 따라 미끄러질 수 있게 한다. 공간 경계와 장애물은 캐릭터 반경까지 고려한다. 마지막 유효 이동 방향을 상태로 유지한다.

화면은 `LayoutBuilder`의 실제 크기로 공간 좌표를 화면 픽셀에 변환한다. 배경, 사서 표식, 가구, 캐릭터는 분리했다. 가구의 아래쪽 Y와 캐릭터 Y로 가구·캐릭터 레이어를 정렬한다. 화면 바닥 터치는 정규화 좌표로 변환하며 장애물 내부 목표는 무시한다. 경로상 장애물에 막힌 목표는 진행이 멈추면 취소한다. 조이스틱 입력은 터치 목표를 취소하고, 해제 시 이동을 멈춘다. 앱이 비활성화되면 입력을 초기화한다. `Ticker`와 lifecycle observer는 화면 종료 시 해제한다. 가까운 지점에서만 상호작용 버튼이 나타나고 버튼은 검증용 메시지만 표시한다. 하단의 직접 접근 버튼은 이동의 대안이다.

## 5. POC-01 이동·충돌·상호작용 검증

| 항목 | 결과 | 근거 |
|---|---|---|
| 상하좌우·대각선 방향과 속도 | PASS | 모델에서 기본 방향·대각선 거리, 방향 상태 검사; 시뮬레이터 조이스틱 실행 |
| 프레임 시간 독립성 | PASS (모델) | 0.1초 1회와 0.01초 10회 이동 거리 비교 |
| 경계·장애물·빠른 이동 | PASS | 2~5초 큰 이동에서도 좌표가 경계/책장 밖에 머무는 단위 테스트 |
| 가구 앞뒤 깊이 정렬 | PASS | 캐릭터를 가구 앞/뒤로 이동시켜 Stack 자식 순서 비교 |
| 상호작용 거리 | PASS | 모델 거리 안팎 테스트; 화면에서 가까울 때 버튼·탭 메시지 검증 |
| 조이스틱 해제·입력 전환 | PASS | 위젯 테스트에서 조이스틱 이동, 해제 후 정지, 바닥 터치 이동 검사 |
| 도달 불가능한 목표 | PASS | 장애물 내부 터치 후 좌표 유지 검사 |
| 작은 화면·화면 종료 | PASS | 320×480 논리 화면 위젯 테스트, 스크롤·dispose 예외 없음 |
| 다른 화면 비율 | PASS (시뮬레이터 표시) | iPhone 17 Pro 시뮬레이터 스크린샷 육안 확인 |
| 앱 백그라운드 입력 초기화 | NOT RUN | 코드에 lifecycle 처리 추가; 실제 전환 시나리오 시험은 미실시 |
| 실기기 Profile 60FPS | NOT RUN | 실제 iPhone Profile 측정 없음 |

## 6. POC-04 추천 알고리즘 및 테스트

입력은 현재 상태 태그, 원하는 휴식 태그, 허용 독서 부담(0~2), 카탈로그 버전, 제외 도서 ID다. 공백 입력·범위 밖 부담·중복/빈 도서 ID 등은 `ArgumentError`로 거부한다. **검수 상태**, 버전, 부담, 제외 ID로 후보를 필터링한다. 현재 태그 일치에 3점, 휴식 목적 일치에 2점을 주고 최고 점수 한 권만 반환한다. 동점이면 안정 ID 사전순으로 결정한다. 이유 문장은 실제 일치한 조건만 포함한다. 적격 후보가 없으면 `null`이다. 과거 대화 기록은 입력 모델에 없다.

테스트는 정상 추천·5점 계산·입력 순서와 무관한 동점 결정·반복 일관성·미검수 제외·버전/부담 필터·잘못된 입력·기존 추천 ID 제외·재추천·후보 고갈·빈 카탈로그·이유와 점수 일치를 확인했다. 이 가중치와 0~2 부담 척도는 **POC 가설**이며 최종 추천 정책/DB 모델로 확정하지 않는다. 의료적 효능 판단은 없다.

## 7. 기존 Foundation 회귀 검증

`flutter test`에 기존 `test/widget_test.dart`가 포함되어 비로그인 상태의 다섯 기능 경로, 뒤로 가기, 로딩·오류·빈 상태, 알 수 없는 경로 오류가 통과했다. POC 실행 후 `flutter run -d ...`로 기본 앱을 다시 실행했다. 기본 앱 빌드와 라우트 연결은 유지됐다. 기존 Foundation 파일의 POC 관련 변경은 없다.

## 8. 전체 생성·변경 파일

이번 POC에서 **새로 생성**: `lib/poc/main.dart`, `lib/poc/space/space_model.dart`, `lib/poc/space/space_poc_page.dart`, `lib/poc/recommendation/recommendation_engine.dart`, `test/poc/space_model_test.dart`, `test/poc/space_poc_page_test.dart`, `test/poc/recommendation_engine_test.dart`, `docs/engineering/PHASE_1C1_SPACE_POC.png`, 이 보고서. 기존 파일 수정은 없다. 추천 POC 화면·스크린샷은 만들지 않았다. 전부 체크포인트 이후 **미추적·미커밋** 상태다.

## 9. 테스트별 PASS / FAIL / NOT RUN 및 근거

| 명령·검증 | 결과 | 근거 |
|---|---|---|
| `flutter pub get` | PASS | 기존 의존성 해결, 패키지 추가 없음 |
| `dart format --output=none --set-exit-if-changed lib test` | PASS | 최종 17개 파일, 변경 0개 |
| `flutter analyze` | PASS | `No issues found!` |
| `flutter test` | PASS | 14개 테스트 통과 (POC 11개 + Foundation 3개) |
| `flutter build ios --simulator -t lib/poc/main.dart` | PASS | POC iOS 시뮬레이터 앱 생성 |
| `flutter build ios --simulator` | PASS | 기본 앱 iOS 시뮬레이터 앱 생성 |
| POC `flutter run -t lib/poc/main.dart -d ...` | PASS | iPhone 17 Pro에서 실행·VM Service 연결; [공간 캡처](PHASE_1C1_SPACE_POC.png) 육안 확인 |
| 기본 앱 `flutter run -d ...` | PASS | POC 종료 후 기본 진입점 재실행·VM Service 연결 |
| `git diff --check` / `git diff --cached --check` | PASS | 출력 없음 |
| 미추적 파일·비밀·빌드 산출물 검사 | PASS | POC 파일과 PNG 열거; 민감 문자열 일치 없음, 빌드 산출물 제외 |
| 실제 기기 Profile·배경 전환·VoiceOver | NOT RUN | 시뮬레이터 Debug 범위 밖 |
| Supabase·오디오·실제 도서 검수 | NOT RUN | Phase 1-C1 범위 밖 |

중간 실행에서 `flutter analyze`는 7개 스타일 lint를 보고했고, 조이스틱 위젯 테스트는 첫 제스처가 `onPanStart`까지만 전달되어 1회 실패했다. 블록/문자열/불필요 import를 수정하고 테스트 제스처에 `onPanUpdate` 이동을 추가했다. **실패 테스트를 삭제하거나 기준을 낮추지 않았고** 재실행으로 통과를 확인했다.

## 10. 기술적 한계 및 실기기 검증 필요 사항

현재 도형 공간은 단일 화면의 고정 사각 장애물만 다룬다. 터치 이동은 경로 탐색이 없어 장애물 너머 목표로 자동 우회하지 않는다. 화면은 이동 중 전체 POC 페이지를 갱신하므로 실기기 Profile 결과에서 비용이 크면 움직이는 레이어만 갱신하도록 바꾼다. 화면 비율에 따라 픽셀 크기의 캐릭터와 정규화 충돌 반경이 다르게 느껴질 수 있어 실기기 보정이 필요하다. 외부 이미지·애니메이션·오디오 자산이 추가되면 성능을 재측정해야 한다. iPhone 실기기에서 60FPS, 터치 조작감, 백그라운드 입력 초기화, 접근성을 검증하지 않았다. 추천 엔진은 검증용 태그·가상 도서만 사용하므로 실제 추천 품질을 입증하지 않는다.

## 11. 제품 코드 재사용 가능 범위

재사용 **후보**는 정규화 좌표/시간 기반 이동·충돌의 핵심 계산과 검수·버전·제외 ID 필터, 결정적 한 권 선택 규칙이다. 이는 POC 결과로 확인한 기술 패턴이지 제품 계약 확정이 아니다. POC 화면, 가상 카탈로그, 테스트용 색·도형·좌표, 가중치 수치는 그대로 제품에 넣지 않는다. POC-02/03 및 팀 합의 후 필요한 코드만 feature 내부로 옮긴다.

## 12. Phase 1-C2 Go / No-Go 판단

**Conditional Go:** Flutter 기본 렌더링과 Dart 추천의 핵심 가능성을 시뮬레이터·단위 테스트로 확인했다. 다음 POC는 독립적으로 착수 가능하다. 제품 기능 채택, 실제 도서 추천 품질, 실기기 성능·보안 합격은 이번 결과로 선언하지 않는다. POC-02 오디오와 POC-03 Auth/RLS는 별도 검증 게이트다.
