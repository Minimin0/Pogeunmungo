# Phase 1-D Engineering Contracts & Security Hardening

**판정: 조건부 승인, Foundation 최종 검수 착수 가능. 제품 계약 승인·제품 DB 적용·실기기 보안/오디오 검증은 아직 완료되지 않았다.** 작업 브랜치 `feature/foundation`, 출발점 `e795423`(기존 POC 체크포인트 `8cb29da7c269cf2a37bbb5bb6e067e4ee860676d` 포함). Phase 1-C3의 외부 조건부 승인을 전제로 POC와 테스트 기준선을 보존했다. 제품 기술 채택안은 Flutter 3.47.2 / Dart 3.13.2, iOS 우선, feature-first + 필요한 MVVM/Repository, Supabase/PostgreSQL/Auth/RLS, `supabase_flutter 2.18.3`, `just_audio 0.10.6`, `audio_session 0.2.4`, pgTAP, GitHub다. 로컬 POC 결과로 Supabase 채택을 **권장**한다. `audio_service`·백그라운드 재생은 P1 검증이다. 버전 업데이트와 제품용 마이그레이션은 하지 않았다.

계약 상세는 [도메인](DOMAIN_CONTRACTS.md), [제품 DB](DATABASE_CONTRACT.md), [보안·개인정보](SECURITY_CONTRACT.md), [팀 병렬 개발](TEAM_DEVELOPMENT_GUIDE.md)을 참조한다. 네 문서 모두 **팀 승인 대기**다. 기준 문서는 [PRODUCT_SPEC_V2](../PRODUCT_SPEC_V2.md)다.

## 검증 결과

| 항목 | 결과와 근거 |
|---|---|
| Git 시작 상태 | `feature/foundation`; staged diff 없음; 시작 시 미추적 `tool/phase_1d_security_test.py` 1개를 검토·수정해 검증 산출물로 포함; 기존 체크포인트 마이그레이션 불변 |
| Dart format | PASS, 25개 파일 확인·변경 0 |
| flutter analyze | PASS, 이슈 0 |
| flutter test | PASS, **25개** 유지 |
| iOS 시뮬레이터 빌드 | PASS, `flutter build ios --simulator`, `Runner.app` 생성 |
| POC 오디오 에셋 | PASS, 빌드된 `App.framework/flutter_assets/assets/poc/audio/`에 검증용 WAV 4개 포함. 실제 청취 품질은 별개 |
| 로컬 DB 재현 | PASS, `supabase db reset`으로 기존 마이그레이션 `20261129163206`과 seed 적용; 로컬 스택 `127.0.0.1:55321/55322`, remote link 없음 확인 |
| pgTAP | PASS, **18개** 유지 |
| 기존 Auth/Data API | PASS, **33 assertion 기준선** (`tool/poc_backend_api_test.py`); 합성 데이터 사용 |
| 확장 Auth/Data API | PASS, **133 assertion** (`tool/phase_1d_security_test.py`); A/B 양방향 SELECT·INSERT·UPDATE·DELETE, 게스트 CRUD 차단, ID 위조/소유권 변경/타 사용자 부모 참조, 직접 Data API, 동의 철회 후 INSERT/UPDATE, JWT 서명 오류·합성 만료, 로그아웃, 계정 삭제 cascade·B 데이터 보존. 응답 행과 소유자 행 재조회로 변경 여부 확인 |
| DB lint/advisor | PASS, public lint 오류 0, security/performance advisor 경고 0. 통과가 제품 스키마 안전성을 증명하지 않음 |
| 의존성 | `dart pub deps`로 직접 3개·전이 트리 및 lockfile 확인. `shared_preferences_android 2.5.5`는 [공식 GHSA-3hpf-ff72-j67p](https://github.com/flutter/packages/security/advisories/GHSA-3hpf-ff72-j67p)의 영향 버전 2.3.3보다 높음. 전체 전이 의존성에 대한 자동 취약점 스캔은 NOT RUN |
| Git diff/비밀 | `git diff --check` PASS; 문서·합성 테스트 스크립트만 변경 대상으로 검토. 실제 토큰·비밀번호·서명 키를 파일에 기록하지 않음 |

검증에 사용한 Supabase CLI는 3.4.0이며 해당 버전의 `--help`로 reset/test/lint/advisors 명령을 확인했다. [Supabase changelog](https://supabase.com/changelog.md), [Auth sessions](https://supabase.com/docs/guides/auth/sessions), [sign out](https://supabase.com/docs/guides/auth/signout), [Data API 보안](https://supabase.com/docs/guides/api/securing-your-api)을 2026-11-30에 확인했다. 해당 최신 변경 중 이번 로컬 계약에 영향을 주는 CLI config 생성 형식 외 직접 적용할 breaking change는 발견하지 못했다.

## 발견 사항과 처리

1. **잔여 access JWT 효력 — 재현, 미해결 정책 위험.** `/auth/v1/logout` 후 refresh token은 거부되지만 기존 access JWT는 1시간 설정의 `exp` 전까지 개인 행을 조회했다. 공식 문서의 동작과 일치한다. 즉시 폐기 요구 시 세션 ID 서버 검증 등 별도 통제가 필요하다. 제품 허용치 승인 전이다.
2. **합성 계정 정리 테스트 결함 — 해결.** 초기 스크립트는 `psql DELETE ... RETURNING`의 `DELETE 1` 출력까지 단일 UUID로 비교해 마지막 검증이 거짓 실패했고 계정 1개가 남았다. 반환 줄 판정으로 수정, 잔여 계정 삭제, 실패 시 합성 계정 정리 훅 추가 후 133개 재검증했다.
3. **동의 철회/저장 경합 — 미검증 설계 위험.** 현재 POC는 순차 요청의 원문 `poc_messages` INSERT/UPDATE를 거부한다. 동시에 실행된 저장이 철회 직전 스냅샷을 읽는 경합은 실증하지 못했다. 제품 DB 계약에 직렬화 검증 게이트를 둔다. POC `poc_conversations`에는 원문 필드가 없으므로 그 테이블의 UPDATE 정책을 현재 원문 취약점으로 분류하지 않는다.
4. **세션 저장·비동기 오디오 — 미해결 제품 게이트.** 설치된 Supabase Flutter 기본 저장은 shared_preferences다. Keychain 전환·기존 세션 삭제는 실기기 미검증이다. POC `JustAudioPort.play()`의 시작 후 Future 오류는 사용자 상태로 전달되지 않는다. 제품에서 오류 스트림/자원 해제 경로를 검증해야 한다.

## 제품 전 필수 검증 및 미확정

공간: 화면 비율별 실제 이동 속도, 발 기준 충돌 일치, 장애물 우회, 비활성화 시 입력 해제, iPhone Profile 성능. 추천: 0점 후보 미추천, 버전 불일치, 실제 15권 검수·권리, 이유와 태그 일치, 가중치/동점 정책. 오디오·대화: 재생 실패와 비동기 오류·dispose, 안전 안내 시 일반 대화/발화음 정지, Unicode 한글 애니메이션, 접근성·동작 감소, 절대 종료 시각 타이머, 실기기 청취/인터럽트/AVAudioSession. 저장/보안: 동시 철회, 실제 발급 JWT의 자연 만료, iOS Keychain 및 캐시·로그 잔존, 개별/전체 대화·계정 삭제 UX, 백업 보존·삭제 한계. 이들은 **NOT RUN 또는 계약 승인 대기**이며 완료로 주장하지 않는다.

Foundation 최종 검수는 시작할 수 있다. 완료 판정은 두 사람의 도메인/DB/보안 계약 승인, 위 P0 게이트 해결, iPhone 실기기 및 코드 서명·설치, 제품 마이그레이션과 RLS 회귀, 학교 Android/APK 제출 의무 확인에 달려 있다. 이 단계에서 최종 UI·아트·서비스 기능, 원격 Supabase 변경, 패키지 설치, push/merge는 수행하지 않았다.
