# Phase 0 · Engineering Readiness

검토일: 2026-11-30 · 범위: 문서 및 읽기 전용 환경 감사 · 기준: [제품 명세 V2](../PRODUCT_SPEC_V2.md)

표기: **확인**은 이 환경의 명령 또는 저장소로 확인한 사실, **미검증**은 실행 증거가 없는 항목, **가설**은 POC로 판단할 설계, **권장**은 팀의 결정을 기다리는 제안이다.

## 1. Executive Summary

**확인:** Flutter/Dart, Xcode, CocoaPods, Swift, Supabase CLI, Docker와 iOS 26.5 시뮬레이터 런타임이 설치되어 있다. 저장소에는 아직 Flutter 앱이 없다. **미검증:** Xcode 27.2와 Flutter 3.47.2의 실제 iOS 빌드 호환성, 실기기 서명·설치, 오디오 플러그인 상호 운용성. `flutter doctor -v`는 iOS 27.2 시뮬레이터 미설치를 경고한다. 현재 iOS 기기는 부팅·연결되지 않았다. 따라서 **기능 개발 Go는 보류**하고, 문서 기반 설계 및 POC 준비는 Go다.

## 2. Environment Audit

| 항목 | 관찰 결과 | 상태 |
|---|---|---|
| OS/Flutter/Dart | macOS 26.6.2 ARM64; Flutter 3.47.2 stable (`/opt/homebrew/share/flutter`); Dart 3.13.2 (`/opt/homebrew/share/flutter/bin/dart`) | 확인 |
| Xcode/Swift | Xcode 27.2 (27B52), `/Applications/Xcode.app/Contents/Developer`; Swift 6.4.2 (`/usr/bin/swift`) | 확인 |
| flutter doctor -v | Flutter ✓, Xcode ! (iOS 27.2 Simulator 미설치), Android ! (라이선스 미동의), 연결 기기 2개(macOS·Chrome) | 확인 |
| iOS 기기·런타임 | iOS 26.5 (23F77) 설치. iPhone 17 Pro를 포함한 시뮬레이터는 모두 Shutdown; `flutter devices`에 iOS 없음 | 확인 |
| CocoaPods / SwiftPM | CocoaPods 1.17.0; Flutter의 SwiftPM 기능 플래그 활성화. 앱이 없어 실제 의존성 해석은 미실행 | 일부 확인 |
| Supabase CLI | 3.4.0 | 확인 |
| Docker / OrbStack | Docker CLI·서버 29.8.2; `orb status` Running | 확인 |
| Git / GitHub | Git 2.53.0; `gh auth status`에서 Minimin0 로그인 확인(인증값 기록하지 않음) | 확인 |

초기 샌드박스 실행은 Flutter 캐시, CoreSimulator 서비스, Docker 소켓, GitHub 인증 저장소 접근 제한으로 실패했다. 제한 밖에서 읽기 전용 명령을 재실행한 결과를 위 표에 사용했다. Android 라이선스 경고는 현재 iOS 우선 개발의 차단 요소가 아니다. Flutter 공식 iOS 설정 문서는 Xcode와 시뮬레이터·실기기 사용을 안내하지만, **이 버전 조합의 빌드 성공을 보증하지 않는다**. 앱 생성 후 iOS 26.5 시뮬레이터 부팅·디버그 빌드 및 실기기 빌드로 확인한다. Xcode의 27.2 런타임 경고가 해당 빌드를 실제로 막는지도 그때 판단한다.

## 3. Repository Audit

**확인:** 시작 시 `develop`은 깨끗했고 `main`, `develop`, 두 원격 추적 브랜치는 모두 `a31c9e5`였다. `feature/foundation`은 없어서 `develop`에서 새로 생성했다. 시작 시 문서 저장소이며 Flutter 프로젝트/테스트/CI는 없다. `README.md`는 앱 구현 전이라고 명시한다. `.gitignore`는 `.env*`, 키스토어, Supabase 임시 상태를 제외하고 `pubspec.lock`을 추적하도록 예외 처리한다. iOS 서명 파일과 Xcode 사용자 데이터는 추후 생성 시 다시 점검한다. `AGENTS.md`와 제품 명세 전체를 검토했다.

**불일치:** 기존 세 문서의 Android 우선 문구와 명세의 Android 디버깅·실기기·APK 산출물·CI·성능 기준이 이번 iOS 우선 결정과 충돌했다. 명세의 P2 `iOS 배포 검증`도 우선 플랫폼과 충돌했다. P0/P1/P2 기능 범위, 서비스 정체성, 개인정보 원칙, 담당자 역할은 유지했다. 학교의 Android/APK 필수 제출 여부는 **미검증**이다.

## 4. Documentation Migration

`README.md`, `AGENTS.md`, 제품 명세의 플랫폼·개발 도구·실기기·CI·성능·산출물 표현을 iOS 기준으로 수정했다. iPhone 시뮬레이터와 실기기, Xcode 디버깅, 개발용 코드 서명, `AVAudioSession` 및 백그라운드 오디오 실기기 검증을 명시했다. Android는 향후 호환성 검증으로 이동했다. P1 백그라운드 재생 우선순위는 유지했다. 앱 구현·패키지 선택은 하지 않았다.

## 5. Architecture Review

| 영역 | 기존 방식과 평가 | 대안·장단점 / 권장 판단 |
|---|---|---|
| 구조·상태·이동 | Feature-first와 필요한 범위의 MVVM/Repository, ChangeNotifier는 2인/P0에 적절한 **가설**. 공통 상태의 소유권과 dispose 누락 위험 | 대안: 전역 상태 프레임워크는 구조화 이점과 의존성 비용이 있다. **권장:** 라우팅은 Flutter Navigator의 명명된 목적지 계약부터 시작, 복잡한 딥링크가 확인되면 재평가. 기능별 ViewModel만 두고 오디오만 공유 상태로 관리 |
| 2.5D·이동 | 위젯 레이어·좌표·깊이 정렬은 현재 공간 범위에 맞는다. 화면 비율, 충돌 경계와 프레임 시간이 위험 | 대안: 게임 엔진은 충돌 도구가 있지만 새 의존성·학습 비용. **권장:** 정규화 좌표와 단순 충돌 영역을 POC에서 측정한 뒤 선택 |
| 추천·대화 | 검수된 로컬 JSON + Dart 가중치·상태 머신은 오프라인 P0에 맞는다. 동점/후보 고갈·예외 상태가 위험 | 대안: 서버 추천은 동기화가 쉽지만 네트워크 의존. **권장:** 현재 방식 유지, 도서 ID·카탈로그 버전 계약과 한 권씩 제안·재추천·빈 후보 테스트 |
| Auth·RLS | 선택 로그인·명시적 저장 동의·사용자 소유권 RLS는 타당. 클라이언트 검사만으로는 부족 | 대안: 로컬 전용은 서버 위험을 줄이지만 기기간 동기화 불가. **권장:** Supabase 채택은 POC 결과 후 확정; 본인 외 CRUD, 부모 대화 소유권, 소유권 변경 차단, 삭제 연쇄 테스트를 게이트로 설정 |
| 로컬·서버 도서 | 로컬 JSON과 서버 books의 ID·검수 상태 불일치는 존재하지 않거나 미검수 도서 추천 위험 | 대안: 단일 로컬 카탈로그는 오프라인 일관성이 쉽고 원격 갱신은 어렵다. **권장:** P0의 추천 기준 데이터는 버전 있는 검수 카탈로그 하나로 정하고 서버 저장 시 동일 ID 검증; 동기화 규칙 팀 합의 필요 |
| 민감 데이터·저장소 | 원문은 동의 후 저장, 과거 원문 자동 추천 제외가 적절. 로그·캐시·백업 및 로그아웃 후 노출 위험 | **권장:** 임시 대화는 세션 메모리, 토큰은 검증된 OS 보안 저장소, 비민감 설정만 일반 로컬 저장소. 철회·개별/전체 삭제·계정 삭제 및 백업 보존 정책을 결정하고 검증 |
| 오디오 | 중앙 제어, 음악·자연음·SFX 분리는 적절. `just_audio`·`audio_service`·`audio_session` 조합 및 iOS 잠금·인터럽트 동작은 미검증 | 대안: 단일 플레이어는 단순하지만 동시 재생에 부적합. **권장:** POC로 3채널·발화음·ASMR의 지연과 중복, 음소거, 이어폰 분리 및 세션 정책 검증. P1 배경 재생은 `UIBackgroundModes=audio`와 AVAudioSession 설정을 실제 기기에서 확인 |
| CI | GitHub Actions의 format/analyze/test와 macOS iOS 시뮬레이터 빌드가 합리적 | 대안: CI 없이 로컬만 검증하면 비용은 낮지만 팀 통합 위험 증가. **권장:** 앱 초기화 후 SDK 고정·캐시·macOS 러너 가용성과 Xcode 선택 확인, 서명 없는 시뮬레이터 빌드부터 적용. 실기기 서명·배포는 별도 절차 |

## 6. Technical Risk Assessment

| 위험 | 수준 | 검증·완화 |
|---|---|---|
| iOS 빌드/서명 미확인, Xcode 런타임 경고 | 높음 | 앱 초기화 후 시뮬레이터 빌드·실기기 설치; 실패 로그로 SDK/런타임 결정 |
| 사용자별 대화 노출·삭제 누락 | 높음 | RLS 양방향 소유권/삭제·로그아웃·백업 정책 테스트 |
| 오디오 패키지/세션 충돌 | 높음 | POC-02와 실기기 잠금·통화·다른 앱 오디오 시험 |
| 도서 검수/로컬·서버 불일치 | 높음 | 안정 ID·버전·검수 상태 계약 및 빈 후보 처리 |
| 2.5D 프레임 드롭·접근성 | 중간 | 기준 iPhone에서 프로파일링, 대체 메뉴·터치 영역·텍스트 대비 검증 |
| 자산 사용 권리·2인 통합 충돌 | 중간 | 에셋 출처 기록, 공통 계약 PR 리뷰 |

## 7. POC Validation Plan

POC는 다음 단계의 **계획**이며 이번 단계에 구현하지 않았다.

| POC | 목적·방식 | 위험 | 성공 기준·시험 | 실패 시 대안 |
|---|---|---|---|---|
| 01 2.5D 이동 | 분리된 배경/가구/아바타 위젯, 정규화 좌표, 깊이 정렬·충돌 영역 | 화면 비율·성능·터치 정확도 | iPhone 시뮬레이터와 실기기에서 이동/충돌/접근·회전/화면 크기 확인, 프로파일에서 목표 60FPS 지향 | 이동 구역 단순화·직접 메뉴 접근 강화 |
| 02 동시 오디오 | 음악·자연음 독립 재생, 짧은 SFX, 중앙 음소거/볼륨 | 플러그인 충돌·세션 중단 | 3채널 동시 재생, 중복 없음, 음소거/재개, 잠금·이어폰 분리·통화 후 제어를 실기기에서 확인 | 효과음 동시성 축소 또는 세션/플러그인 조합 재평가 |
| 03 Auth/RLS | 로컬 Supabase에서 두 계정과 비로그인 CRUD, 소유권·삭제 정책 | 타인 데이터 조회·수정, 원문 잔존 | A/B 교차 접근 모두 거부, 익명 개인 데이터 거부, 대화 삭제 연쇄 및 소유권 변경 차단을 pgTAP/클라이언트로 확인 | 원격 개인 기록 기능 보류, 로컬 임시 경험만 유지 |
| 04 추천 | 검수 JSON 고정 fixture와 Dart 점수·재추천 | 중복/미검수/후보 고갈 | 입력별 한 권·검수 ID만 반환, 동점 결정적, 재추천·0건 테스트 | 규칙·후보 수 단순화, 수동 검수 목록 확대 |
| 05 몽글 대화 | Dart 상태 머신과 프레임/표정 애니메이션, 발화·책 ASMR | 소리 과다·타이밍·접근성 | 건너뛰기/위기 안내/무음 모드, 빠른 연속 탭 시 효과음 중복 없음, 화면 낭독·감소된 동작 확인 | 애니메이션·발화 빈도 축소, 텍스트 중심 유지 |

## 8. Foundation Implementation Plan

1. **프로젝트 초기화:** 다음 단계에서 `feature/*`에 Flutter 기본 템플릿을 생성하고 iOS 시뮬레이터 빌드부터 확인. 이번 단계에는 `flutter create` 금지. Xcode에서 빌드·디버깅하고 개발용 실기기에서 서명·설치 확인.
2. **버전:** 현재 Flutter 3.47.2/Dart 3.13.2를 후보로 기록. 시뮬레이터 빌드와 각 패키지 호환성 확인 후 팀이 SDK 및 정확한 패키지 버전을 고정하고 `pubspec.lock` 커밋. 무검증 업데이트 금지.
3. **식별자·서명:** 팀 소유의 역도메인 Bundle Identifier와 Apple 팀/프로비저닝 권한을 확인한 뒤 고정. 개인 서명 자산·프로파일을 저장소에 넣지 않고 개발용 실기기 설치를 재현 가능하게 문서화.
4. **구조:** `lib/app`(진입·라우팅·테마), `lib/features/{space,librarian,recommendation,bookshelf,rest,auth}`(각 feature의 view/view_model/data), `lib/shared`(공통 모델·위젯·계약)만 필요에 따라 생성. 빈 계층은 만들지 않음.
5. **공통 계약:** Book(id, 검수 상태, 카탈로그 버전), Recommendation(도서 ID·이유), 대화 상태/입력/전이, AudioState(채널·볼륨·mute), 세션/저장 동의, 저장/삭제 결과와 오류를 우선 합의. 권장안이며 필드 상세는 POC 뒤 확정.
6. **디자인·에셋:** 명세의 색·타이포·대비·버튼/빈 상태/오류 상태를 토큰으로 정리. `assets/images/{space,characters,books}`, `assets/audio/{music,nature,sfx}`, 검수 도서 JSON과 라이선스 기록을 분리. 전체 화면 이미지 사용 금지.
7. **로컬 백엔드:** Supabase 채택 합의 뒤 CLI/Docker 기반 로컬 Auth·DB, 마이그레이션·seed fixture·RLS 테스트를 구성. 원격 프로젝트는 별도 결정. 민감 원문 fixture 사용 금지.
8. **테스트·CI:** Dart 단위·위젯·통합·pgTAP 테스트를 변경 범위에 맞춰 작성. `dart format`, `flutter analyze`, `flutter test`와 macOS 러너 iOS 시뮬레이터 빌드 전략을 검증 후 PR 게이트로 적용. 실기기 오디오·서명은 수동 체크.
9. **팀원 합류 전:** 우선 플랫폼·Bundle ID·서명 담당·데이터 계약·카탈로그 원본·대화 보존/삭제 정책·POC 결과를 합의하고, 초기화된 앱의 시뮬레이터 실행과 PR 검증을 재현 가능하게 문서화.

## 9. Decision Required

| 결정 | 현재 상태 / 권장 검토 |
|---|---|
| 학교 Android/APK 제출 의무 | **미확인.** 과제 요구사항 확인 후 Android 산출물 범위 결정 |
| Xcode 27.2 런타임·Flutter 빌드 | **미검증.** POC 전 시뮬레이터 부팅·빌드로 호환성 확인 |
| Supabase 채택·로그인 상세 | **제안.** POC-03 보안/오프라인 범위와 팀 합의 후 결정 |
| Bundle ID·개발 팀·실기기 | **미확정.** 소유권과 코드 서명 수단 확인 |
| 대화 보존·철회·백업 삭제 | **미확정.** 개인정보 정책 및 UX 확정 |
| 카탈로그 원본·동기화·권리 | **미확정.** 검수 주체, 버전, 자산 권리 확인 |
| 오디오 패키지·세션 정책 | **미검증.** POC-02 결과와 iOS 실기기 시험으로 결정 |
| macOS CI 범위/비용 | **미확정.** 러너·Xcode 가용성 확인 후 적용 |

## 10. Go / No-Go Assessment

**Go:** iOS-first 문서 정리와 POC·초기화 준비. **No-Go:** 실제 앱 기능 개발 착수 또는 iOS 빌드 호환성 선언. 핵심 선행 조건은 시뮬레이터 부팅/빌드, 실기기 서명 경로, POC 보안·오디오 결과와 팀의 미확정 항목 합의다. 이번 단계에는 앱 빌드·`flutter analyze`·`flutter test`·DB 테스트를 실행하지 않았다.

### 근거 문서

- [Flutter iOS 개발 설정](https://docs.flutter.dev/platform-integration/ios/setup)
- [Flutter Swift Package Manager](https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers) — Flutter 3.44부터 기본 사용, 미지원 플러그인은 CocoaPods 대체 경로를 제공한다고 안내
- [Apple 미디어 재생 구성](https://developer.apple.com/documentation/avfoundation/configuring-your-app-for-media-playback) 및 [Background Modes](https://developer.apple.com/documentation/xcode/configuring-background-execution-modes)
