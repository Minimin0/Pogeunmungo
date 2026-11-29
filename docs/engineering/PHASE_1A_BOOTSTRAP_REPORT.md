# Phase 1-A · Flutter Bootstrap & iOS Build Validation

검증일: 2026-11-30 · 브랜치: `feature/foundation` · 대상: iPhone 17 Pro Simulator (iOS 26.5, `391C5C0B-7F29-4F7E-BAFA-A6EA9FCBECCD`)

## 실제 작업

- `AGENTS.md`, `docs/PRODUCT_SPEC_V2.md`, [Phase 0 보고서](PHASE_0_READINESS.md), `README.md`를 검토하고 Phase 0 변경 내용을 유지했다.
- Flutter 3.47.2의 `--empty` iOS 템플릿을 임시 디렉터리에 생성해 기존 저장소 문서와 `.gitignore`를 덮어쓰지 않고 앱 파일만 루트로 가져왔다. 프로젝트명은 `pogeunmungo`다.
- iOS 표시 이름을 `포근문고`로 지정했다. Bundle Identifier `dev.example.pogeunmungo`는 **시뮬레이터 검증용 임시 값**이며 배포용 식별자와 개발 팀은 미정이다.
- Flutter 기본 화면과 `flutter_test` 위젯 스모크 테스트만 두었다. 실제 서비스 기능·최종 디자인·Supabase·외부 런타임 패키지는 추가하지 않았다. 템플릿의 개발 의존성 `flutter_lints`는 유지했다.
- 기본 앱 실행 → 화면 문구 임시 변경 → Hot Reload → 시뮬레이터 화면 확인 → 문구 원복 → 종료 → 재실행을 검증했다. [Hot Reload 화면](PHASE_1A_HOT_RELOAD.png)에 임시 문구가 보인다. 최종 소스는 `Hello World!`로 복원했고 재실행 화면에서도 확인했다.

## 생성 및 변경 파일

- 생성: `.metadata`, `analysis_options.yaml`, `pubspec.yaml`, `pubspec.lock`, `lib/main.dart`, `test/widget_test.dart`, Flutter 생성 `ios/` 프로젝트 및 기본 에셋, 이 보고서, Hot Reload 스크린샷.
- 수정: `README.md`의 현재 단계·실행 안내. Phase 0의 iOS 우선 안내는 유지했다.
- 보존: `AGENTS.md`, `.gitignore`, `docs/PRODUCT_SPEC_V2.md`, `docs/engineering/PHASE_0_READINESS.md`는 작업 전후 SHA-1이 동일하다. 기존 Git 이력·브랜치는 변경하지 않았다. Phase 0의 미커밋 변경도 그대로 남아 있다.
- Git 상태의 `docs/engineering/`과 앱 파일은 아직 미추적이다. 커밋·푸시하지 않았다.

## 실행 명령과 결과

| 명령 / 검증 | 결과 | 근거 |
|---|---|---|
| `flutter create --empty --platforms=ios --project-name=pogeunmungo --org=dev.example --no-pub /private/tmp/pogeunmungo_phase1a_template` | PASS | 51개 템플릿 파일 생성; 루트에는 필요한 파일만 복사 |
| `flutter pub get` | PASS | 의존성 해결·`pubspec.lock` 생성 |
| `dart format --output=none --set-exit-if-changed lib test` | PASS | 2개 파일, 변경 0개 |
| `flutter analyze` | PASS | `No issues found!` |
| `flutter test` | PASS | `bootstrap app renders`; `All tests passed!` |
| `xcrun simctl boot ...` / `bootstatus ... -b` | PASS | iPhone 17 Pro 부팅 완료 |
| `flutter build ios --simulator` | PASS | Xcode build 36.9초, `build/ios/iphonesimulator/Runner.app` 생성 |
| `flutter run -d 391C5C0B-7F29-4F7E-BAFA-A6EA9FCBECCD` | PASS | iPhone 17 Pro에 앱 실행, Dart VM Service 연결 |
| Hot Reload (`r`) | PASS | `Reloaded 1 of 754 libraries in 272ms`; 캡처 화면에서 `Hot Reload 확인` 문구 확인 |
| 앱 종료 (`q`) 및 `xcrun simctl launch ... dev.example.pogeunmungo` | PASS | 종료 후 재실행 PID 39545; 화면에서 복원된 `Hello World!` 확인 |
| `git diff --check` | PASS | 출력 없음, 종료 코드 0 |
| 기존 문서 보존·생성 파일 확인 | PASS | 사전/사후 해시 비교 및 `git status --short --untracked-files=all` 확인 |
| iOS 실기기 서명·설치 | NOT RUN | 실기기/최종 Bundle ID·개발 팀이 이 단계에 준비되지 않음 |
| 서비스 기능·오디오·RLS 검증 | NOT RUN | Phase 1-A 범위 밖 |

## SDK 호환성 및 발견 사항

**검증 범위의 호환성 PASS:** Flutter 3.47.2, Dart 3.13.2, Xcode 27.2, 설치된 iOS 26.5 런타임 조합으로 기본 앱의 시뮬레이터 빌드·실행·Hot Reload·재실행에 성공했다. `flutter doctor -v`의 iOS 27.2 런타임 미설치 경고는 이 기본 앱의 iOS 26.5 시뮬레이터 빌드를 막지 않았다. 따라서 런타임이나 SDK를 업그레이드하지 않았다. 실제 기기 코드 서명이나 향후 플러그인 호환성까지 입증한 결과는 아니다.

**의존성:** `pubspec.yaml`의 런타임 의존성은 Flutter SDK뿐이다. 개발 의존성은 Flutter SDK의 `flutter_test`와 템플릿의 `flutter_lints: ^6.0.0`이다. `pub get`은 잠금 파일의 일부 전이 패키지에 더 최신 버전이 있다고 알렸지만 업데이트하지 않았다. `pubspec.lock`은 앱 재현성을 위해 보존한다.

## 남은 위험과 Phase 1-B 판단

- **Conditional Go:** Phase 1-B의 POC와 기초 계약 검증은 시작 가능하다. 최소 iOS 시뮬레이터 빌드 위험은 해소됐다.
- 실기기 서명·설치, 최종 Bundle Identifier, 학교의 Android/APK 제출 의무는 미확정이다.
- 오디오 플러그인·`AVAudioSession`, 2.5D 성능, Supabase Auth/RLS 및 개인정보 삭제는 아직 검증하지 않았다. 각 POC와 별도 실기기 시험이 필요하다.
- 기본 Flutter 아이콘과 `Hello World!` 화면은 검증용 템플릿이며 최종 앱 디자인이 아니다.
