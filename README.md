# 포근문고 · Pogeunmungo

> 마음이 지친 날, 책 한 권이 먼저 다가오는 곳.

Flutter와 Dart로 구현하는 2.5D 감성 서점. 몽글 사서와의 대화, 감정 기반 도서 추천, 개인 책장과 음악·자연음 휴식을 하나의 방문 경험으로 연결한다.

## 프로젝트 현황

- 서비스 개선 방향: V2.0 확정
- 현재 단계: Foundation 기술 POC 및 계약 검토 완료, 팀 리뷰 방향 합의; PR 병합 및 제품 기능 개발 전
- [Foundation 리뷰 합의 (25개 항목)](docs/engineering/FOUNDATION_REVIEW_DECISIONS.md)
- [팀 개발 가이드](docs/engineering/TEAM_DEVELOPMENT_GUIDE.md)
- 필수 기술: Flutter / Dart, iOS 우선 (Android는 향후 호환성 검증)
- 백엔드 권장안: Supabase / PostgreSQL (팀 확인 및 기술 검증 필요)
- [통합 기획서 V2.0](docs/PRODUCT_SPEC_V2.md)
- [개발 및 Codex 작업 규칙](AGENTS.md)
- [Phase 0 엔지니어링 준비 보고서](docs/engineering/PHASE_0_READINESS.md)
- [공통 기반 보고서](docs/engineering/PHASE_1B_FOUNDATION_REPORT.md)

## 협업

| 브랜치 | 목적 |
| --- | --- |
| main | 안정적인 최종 버전 |
| develop | 통합 개발 |
| feature/* | 기능 단위 개발 |
| fix/* | 오류 수정 |
| refactor/* | 구조 개선 |

`develop` 최신 상태에서 작업 브랜치를 만들고, 작업 완료 후 Pull Request로 `develop`에 통합한다. `main`은 검증된 결과만 반영한다. 브랜치 보호 설정은 별도로 확인한다.

## 시작하기

```bash
git clone https://github.com/Minimin0/Pogeunmungo.git
cd Pogeunmungo
git switch develop
```

Flutter 3.47.2 / Dart 3.13.2에서 기본 iOS 앱을 검증했다. `flutter pub get` 후 iPhone 시뮬레이터에서 `flutter run`으로 실행할 수 있다. 자세한 결과는 [Phase 1-A 보고서](docs/engineering/PHASE_1A_BOOTSTRAP_REPORT.md)를 참고한다.

iOS 개발은 macOS의 Xcode, iPhone 시뮬레이터와 실기기를 기준으로 검증한다. 프로젝트 초기화 후 시뮬레이터 실행, Xcode 빌드·디버깅, 개발용 실기기 코드 서명과 설치를 확인한다. 백그라운드 오디오와 `AVAudioSession` 동작은 실기기에서 별도로 검증한다. 학교의 Android 또는 APK 필수 제출 여부는 확인 전이다.

## 제품 원칙

비로그인 접근, 한 권씩 추천, 사용자의 선택 존중, 과거의 아픔을 먼저 언급하지 않는 대화, 선택적 기록 저장, 비의료적 휴식 경험. 실제 사용자 데이터나 비밀 키는 저장소에 올리지 않는다.
