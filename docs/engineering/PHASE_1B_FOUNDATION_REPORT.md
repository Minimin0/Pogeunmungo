# Phase 1-B · Common Engineering Foundation

검증일: 2026-11-30 · 브랜치: `feature/foundation` · 기준: Flutter 3.47.2 / Dart 3.13.2 / Xcode 27.2 / iPhone 17 Pro Simulator (iOS 26.5)

## 1. Executive Summary

**Conditional Go — Phase 1-C POC 착수 가능.** 비로그인으로 열리는 공통 앱 진입점, 임시 기능 라우트, 공통 테마와 버튼·상태 위젯을 구축했다. 포맷, 분석, 위젯 테스트, iOS 시뮬레이터 빌드 및 실제 실행이 통과했다. 실제 서비스 기능·인증·DB·오디오 구현은 없다.

## 2. 실제 구현 내역

- `main.dart`는 `bootstrap()` 호출만 담당한다. 초기화 함수는 Flutter 바인딩 준비와 최상위 `PogeunmungoApp` 실행을 맡는다. 현재 비동기 초기화나 로그인 게이트는 없다.
- Flutter `MaterialApp`의 이름 있는 경로로 기본 공간, 선택적 로그인, 사서, 추천, 책장, 휴식 진입점을 등록했다. 등록되지 않은 경로는 오류 화면으로 간다.
- 공간 화면은 **기능 연결 확인용 임시 메뉴**이며 실제 2.5D 공간이나 최종 UI가 아니다. 나머지 기능은 공통 빈 상태 임시 화면만 연다.
- 공통 버튼과 로딩·오류·빈 상태 위젯을 만들었다. 오류 상태는 필요 시 재시도 콜백을 받는다.

## 3. 디렉터리 구조 및 책임

| 경로 | 현재 책임 |
|---|---|
| `lib/main.dart` | 최소 실행 진입점 |
| `lib/app/bootstrap.dart` | 앱 초기화 |
| `lib/app/pogeunmungo_app.dart` | 최상위 위젯 및 경로 연결 |
| `lib/app/routes.dart` | 기능 진입 경로 이름 계약 |
| `lib/app/theme.dart` | 공통 디자인 토큰과 테마 |
| `lib/features/space/space_page.dart` | 비로그인 임시 홈·기능 진입 메뉴 |
| `lib/shared/app_button.dart` | 공통 버튼 |
| `lib/shared/app_status.dart` | 로딩·오류·빈 상태 |
| `lib/shared/feature_placeholder.dart` | 기능 구현 전 공통 임시 화면 |
| `test/widget_test.dart` | 비로그인 라우팅·상태·오류 경로 검증 |

`auth`, `librarian`, `recommendation`, `bookshelf`, `rest`는 라우트만 예약했다. 실제 책임이 아직 없으므로 빈 기능 디렉터리·ViewModel·Repository를 만들지 않았다. 기능 POC가 시작되면 각 팀원이 해당 화면과 데이터 책임을 자기 feature 아래로 옮기며 공통 라우트 계약을 리뷰한다.

## 4. 공통 디자인 시스템

제품 명세 V2의 색상 제안인 Deep Wood `#392419`, Warm Brown `#865435`, Natural Wood `#C18D5C`, Soft Amber `#F0A75B`, Cream `#F5EDE0`, Soft Sage `#929C79`를 토큰으로 정의했다. 현재 화면은 Deep Wood와 Cream을 주로 사용한다. 타이포그래피 24/16sp, 간격 8/16/24, 모서리 반경 12은 **검증용 임시 수치**이며 최종 디자인 확정치가 아니다. 공통 버튼의 최소 높이 48, `SafeArea`, 스크롤 가능한 홈, 시스템 텍스트 크기에 따르는 텍스트, 상태 메시지의 live region을 사용했다. 실제 명도 대비·VoiceOver·큰 글자·작은 기기 검증은 남아 있다.

## 5. 라우팅 및 초기화 구조

`main → bootstrap → PogeunmungoApp → / (SpacePage)`로 시작한다. `/auth`, `/librarian`, `/recommendation`, `/bookshelf`, `/rest`는 독립된 경로 이름을 갖고 현재는 공통 임시 화면을 표시한다. 홈에 인증 확인 로직이 없으므로 비로그인 사용자가 모든 임시 경로에 접근할 수 있다. 알 수 없는 경로는 `화면을 찾을 수 없습니다` 오류 상태를 표시하고 뒤로 돌아갈 수 있다. 로딩·오류·빈 상태는 향후 기능에서 사용할 공통 위젯이며 실제 데이터 로딩은 아직 없다. ChangeNotifier는 관리할 상태가 없어 도입하지 않았다.

## 6. 협업 및 보안 기준

- SDK 후보는 검증된 Flutter 3.47.2 / Dart 3.13.2. 현재 Xcode 27.2와 iOS 26.5 시뮬레이터에서 검증했다. `pubspec.lock`은 `.gitignore`의 예외로 **추적 가능하지만 현재 미커밋**이다. Phase 1-C에서 패키지 호환성 검증 뒤 버전을 팀과 고정한다.
- `.gitignore`에 `.DS_Store`, `*.p8`, `*.p12`, `*.mobileprovision`을 추가했다. `build/`, `ios/Flutter/Generated.xcconfig`, `ios/**/xcuserdata`, `.env*` 등 기존 제외 규칙을 유지했다. `git check-ignore`로 빌드 앱, 생성 xcconfig, `.DS_Store` 제외와 `pubspec.lock` 예외를 확인했다. `.gitignore`는 사고 방지 보조 수단이며 비밀 키 검사·리뷰를 대체하지 않는다.
- 기존 역할 분담 유지: 노대영은 공간·도서·책장 중심, 최민은 인증·사서·추천·휴식 중심. `app/`, `shared/`, 경로 이름, 공통 모델 변경은 양쪽 영향이 있어 PR에서 함께 검토한다. 각 feature 내부 구현은 해당 담당 영역에서 진행한다.
- 합의 대기 계약: Book의 안정 ID·검수 상태·카탈로그 버전, 추천 입력·결과·재추천/빈 후보, 대화 상태·이벤트·안전 중단, Auth 세션·비로그인/저장 동의, 책장/추천 이력 소유권, AudioState·음소거, 저장·삭제 오류 결과. 이번 단계에서 DB 스키마나 패키지 API로 확정하지 않았다.
- 에셋 위치·권리 기록 규칙은 [ASSETS.md](ASSETS.md)에 있다. 실제 에셋 디렉터리나 존재하지 않는 경로는 `pubspec.yaml`에 등록하지 않았다.
- GitHub Actions는 **계획만** 작성했다. 우선 `dart format`, `flutter analyze`, `flutter test`를 PR 검증 후보로 두고, macOS iOS 시뮬레이터 빌드는 러너 이미지의 Xcode/런타임과 계정 요금·분 가용성 확인 후 추가한다. GitHub의 [러너 이미지 목록](https://github.com/actions/runner-images#available-images)과 [Xcode 27 이미지](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)는 가용성 확인의 출발점이며 이 저장소에서 CI를 실행한 결과는 아니다. 워크플로·유료 러너는 추가하지 않았다.

## 7. 생성·변경 파일 전체 목록

**Phase 1-B 변경:** `.gitignore`, `README.md`, `lib/main.dart`, `test/widget_test.dart`.

**Phase 1-B 생성:** `lib/app/bootstrap.dart`, `lib/app/pogeunmungo_app.dart`, `lib/app/routes.dart`, `lib/app/theme.dart`, `lib/features/space/space_page.dart`, `lib/shared/app_button.dart`, `lib/shared/app_status.dart`, `lib/shared/feature_placeholder.dart`, `docs/engineering/ASSETS.md`, `docs/engineering/PHASE_1B_FOUNDATION_REPORT.md`, `docs/engineering/PHASE_1B_FOUNDATION.png`.

**이전 단계 미커밋 변경 보존:** `AGENTS.md`, `docs/PRODUCT_SPEC_V2.md`, `docs/engineering/PHASE_0_READINESS.md`, `docs/engineering/PHASE_1A_BOOTSTRAP_REPORT.md`, `docs/engineering/PHASE_1A_HOT_RELOAD.png`, `.metadata`, `analysis_options.yaml`, `ios/`의 Flutter 기본 프로젝트 전체, `pubspec.yaml`, `pubspec.lock`. `README.md`에는 이전 단계 변경 위에 이번 보고서 링크만 추가했다. 기존 문서와 iOS 설정을 되돌리거나 덮어쓰지 않았다.

**미추적 파일 검토:** `git status --short --untracked-files=all`로 앱·문서·스크린샷과 생성된 iOS 프로젝트 파일 전체를 열거했다. `docs/.DS_Store`는 이번 `.gitignore` 규칙으로 제외된다. 빌드 앱과 생성 xcconfig도 제외된다. 소스·iOS 설정·새 보고서에 대한 민감 문자열 검색에서 토큰·비밀 키 일치 파일은 없었다.

## 8. 실행 명령 및 검증 결과

| 명령 / 검증 | 결과 | 관찰 |
|---|---|---|
| `flutter pub get` | PASS | 기존 의존성 해결; 새 런타임 패키지 없음 |
| `dart format lib test` | PASS | 10개 파일 정리 |
| `dart format --output=none --set-exit-if-changed lib test` | PASS | 최종 변경 0개 |
| `flutter analyze` | PASS | `No issues found!` |
| `flutter test` | PASS | 3개 위젯 테스트 통과: 5개 기능 경로·뒤로 가기, 상태·재시도, 알 수 없는 경로 오류 |
| `flutter build ios --simulator` | PASS | 최종 빌드 8.3초, `build/ios/iphonesimulator/Runner.app` 생성 |
| `flutter run -d 391C5C0B-7F29-4F7E-BAFA-A6EA9FCBECCD` | PASS | 최종 코드가 iPhone 17 Pro 시뮬레이터에서 실행, VM Service 연결 |
| 화면 캡처·육안 확인 | PASS | [PHASE_1B_FOUNDATION.png](PHASE_1B_FOUNDATION.png)에 비로그인 홈과 다섯 진입 버튼 표시 |
| `git diff --check` | PASS | 출력 없음, 종료 코드 0 |
| 기존 문서·기능 보존 | PASS | `AGENTS.md`, 제품 명세, Phase 0·1-A 보고서와 iOS 설정·기본 의존성 유지. 이전 단계 앱 화면만 이번 임시 홈으로 교체 |
| 실제 iOS 실기기·VoiceOver·CI | NOT RUN | 이번 단계의 시뮬레이터/계획 범위 밖 |

## 9. 발견된 문제 및 해결 근거

- Phase 1-A의 기본 `Hello World!` 화면은 기능 진입 경로가 없었다. 최소 홈 메뉴와 이름 있는 경로로 연결했다.
- 알 수 없는 경로는 기본 라우팅에서 예외가 될 수 있어 오류 화면과 뒤로 가기 경로를 추가했다. 위젯 테스트로 확인했다.
- `docs/.DS_Store`가 미추적 파일로 보였다. `.gitignore`에 macOS 메타데이터 규칙을 추가해 추적 대상에서 제외했다.
- `pub get`이 잠금 파일의 전이 패키지 2개에 더 최신 버전이 있음을 알렸지만, 호환성 검증 없는 업데이트를 하지 않았다.

## 10. 미확정 기술 사항

최종 Bundle Identifier·실기기 코드 서명, 학교 Android/APK 요구, Supabase POC-03 후 채택 여부, 민감 대화 저장·삭제 정책, 도서 카탈로그 계약, 오디오 패키지·세션 정책, 실제 디자인 수치·에셋 권리, CI 러너/비용·Xcode 이미지, 접근성 실기기 기준은 미확정이다.

## 11. Phase 1-C Go / No-Go 판단

**Conditional Go:** 앱 진입·라우팅·공통 상태·시뮬레이터 빌드 기반이 실제 검증을 통과했으므로 Phase 1-C의 독립 POC를 시작할 수 있다. POC 성공 전 Supabase·오디오 패키지·데이터 스키마를 제품 아키텍처로 확정하거나 실제 서비스 기능 완료로 보고하지 않는다. 실기기 서명과 오디오·접근성 검증은 별도 게이트다.
