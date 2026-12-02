# Domain A 진행 현황

기준: `develop` / Foundation `6b86923cd53c6e31ac936e2935b21a0829d4b457`. 담당: 최민. [제품 명세](../PRODUCT_SPEC_V2.md), [팀 합의](FOUNDATION_REVIEW_DECISIONS.md), [보안 계약](SECURITY_CONTRACT.md)을 따른다.

## 현재 단계

2026-12-02 게스트 수직 슬라이스는 `feature/domain-a-guest-journey`에서
로컬 구현·검증했다. 기준 develop 및 공통 계약 보완 별도 브랜치, 실제로
통과한 여정 테스트와 시뮬레이터 캡처 범위는
[Development 02 보고서](DOMAIN_A_DEVELOPMENT_02_REPORT.md)에 기록했다.
실제 개인정보·서버 저장 및 릴리스 게이트는 계속 미완료다.

2026-12-01 통합 작업은 `origin/develop` `8dd027c`에서 분기한
`feature/domain-a-development-01`에서 진행했다. Integration 02의 공통 계약
보완 두 건을 순서대로 적용하고 초안 PR #6·#8을 로컬에서 결합했다. 원본 브랜치,
원격 PR 및 운영 DB는 변경하지 않았다. 세부 검증과 남은 게이트는
[개발 01 보고서](DOMAIN_A_DEVELOPMENT_01_REPORT.md)를 따른다.

| 단계 | 브랜치 | 상태 | 커밋·PR |
| --- | --- | --- | --- |
| 2-A1 인증·세션 | `feature/auth` | 독립 구현 및 검증 완료, 공통 계약 연결 대기 | `6dea631`; [초안 PR #6](https://github.com/Minimin0/Pogeunmungo/pull/6) |
| 2-A2 사서 대화 | `feature/librarian` | 독립 선택형 흐름 검증 완료, 추천·오디오·공통 라우트 연결 대기 | `3aedcd4`; [초안 PR #8](https://github.com/Minimin0/Pogeunmungo/pull/8) |
| 2-A3 추천 | `feature/domain-a-development-01` | 합성 도서 기반 단일 선택 엔진 구현·검증, UI·실제 카탈로그 연결 대기 | [개발 01 보고서](DOMAIN_A_DEVELOPMENT_01_REPORT.md) |
| 2-A4 휴식·오디오 | `feature/rest-audio` | 합성 소스 기반 독립 로직·기본 화면·fade 검증, 실기기·Sfx 대기 | `6244d73`; [초안 PR #12](https://github.com/Minimin0/Pogeunmungo/pull/12) |
| 2-A5 개인 기록·DB | 미생성 | 제품 DB·보안 계약 대기 | 없음 |
| 2-A6 설정·개인정보·안전 | 미생성 | 보안 정책 대기 | 없음 |
| 2-A7 디자인·QA | 미생성 | 승인 디자인·실기기 대기 | 없음 |

## A1 결과

- `AuthSnapshot`, `AuthRepository`, Supabase 구현, 테스트용 Fake, Auth ViewModel·화면을 `lib/features/auth/` 안에 구현했다. SDK 토큰과 원문 오류는 UI 모델에 전달하지 않는다. 게스트, 가입 확인 대기, 로그인, 로그아웃, 계정 교체, 만료 표현을 다룬다.
- 검증: `dart format` 통과; `flutter analyze` 0건; `flutter test` 30 통과·로컬 선택 테스트 1 건 기본 실행에서 skip(기존 25 유지); 로컬 Auth 통합 테스트 1 통과; `flutter build ios --simulator` 통과. 합성 로컬 계정 1개는 시험 후 삭제했다. 자세한 절차와 제한은 [A1 보고서](PHASE_2A1_AUTH_REPORT.md).
- 발견·해결: 로컬 직접 `SupabaseClient`는 기본 PKCE에 async storage가 필요했다. 테스트 전용 클라이언트를 implicit 흐름으로 구성했다. 늦게 끝난 세션 복원이 새 계정 상태를 덮지 않도록 ViewModel이 작업 완료 후 현재 Repository 상태를 읽는다.
- 미해결 보안: Keychain 저장·실기기 세션 삭제, 기존 access JWT 잔여 효력, 제품 개인 데이터 읽기·쓰기 세션 검사, 캐시·구독 정리, 자연 만료 및 계정 삭제는 NOT RUN. 실제 개인정보 서버 저장 금지.
- 팀원 의존성: 공통 `Result<T>`·오류 코드 및 라우트 PR이 develop에 병합된 뒤 Repository 반환과 앱 진입 경로를 연결한다. 노대영의 책장 Repository가 인증 상태 변경 시 캐시·지연 응답을 제거해야 한다.

## 다음 작업과 전체 완료 조건

2-A2의 선택형 상태 머신·위젯은 합성 선택지로 검증했다(보고서는 `feature/librarian`의 PR #8). 2-A4의 오디오·휴식 기본 로직은 합성 소스로 검증했다(보고서는 `feature/rest-audio`의 PR #12). 다음 작업은 공통 Book 계약을 확인한 뒤 합성 도서 기반 2-A3 추천 로직이다. A1/A2/A4의 공통 연결과 Keychain·음원 권리·실기기 게이트는 후속 PR로 추적한다. A5·A6의 서버 개인 기록은 제품 DB·동의·세션 정책 및 [보안 게이트](SECURITY_CONTRACT.md)의 승인을 기다린다.

Domain A 완료 조건은 각 P0 여정의 오류·빈 상태와 접근성, 독립 PR 교차 리뷰, 전체 Flutter/iOS 회귀, 제품 RLS·A/B 직접 API, 실제 iPhone 오디오·세션·계정 전환, 권리 검수 및 출시 개인정보 게이트 통과다. 조건부 항목을 완료로 계산하지 않는다.
