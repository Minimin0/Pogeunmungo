# Phase 1-E Foundation Final Review & Team Handoff

**최종 판정: 합성 데이터 기반의 독립 제품 개발 착수 가능. 실제 개인정보의 서버 저장 및 제품 출시 불가.** Phase 1-D는 조건부 승인 상태다. 기준은 [제품 명세](../PRODUCT_SPEC_V2.md), [Phase 1-D 판정](PHASE_1D_CONTRACT_REPORT.md), [도메인](DOMAIN_CONTRACTS.md)·[DB](DATABASE_CONTRACT.md)·[보안](SECURITY_CONTRACT.md)·[팀 가이드](TEAM_DEVELOPMENT_GUIDE.md)다. 네 계약의 승인 상태는 여전히 **팀 승인 대기**이며 이번 보완으로 정책을 확정하지 않았다.

## 계약 정합성 결론

| 발견한 불일치 | 이번 수정 |
|---|---|
| Dart Book에 `keywords` 없음; 날짜·UUID·배열 표현 모호 | Book 필드와 DB `books`를 맞추고 UUID 정규 문자열, `date`의 `YYYY-MM-DD`, UTC 시각, JSON/`text[]` 규칙 명시 |
| 카탈로그 버전을 앱에서만 확인 | 이력·책장 INSERT에 버전을 포함하고 서버의 도서 행 잠금 검증 권장. 버전별 도서+복합 FK는 승인 대안 |
| 추천 이력에 `response`가 있는데 UPDATE 금지 | 제안 1행의 null 응답을 수락/거절로 단회 변경, 재추천은 새 제안 행. INSERT null·UPDATE 전이/컬럼 제한을 DB에서 강제하도록 명시. append-only 사건 행은 대안 |
| 이력·책장 관계와 게스트 책장 수명 모호 | 추천 수락은 자동 보관하지 않음. 게스트 책장은 앱 세션 메모리 한정, 자동 병합하지 않는 권장안과 명시적 가져오기 대안 제시 |
| 공통 오류·Repository 소유권 부재 | `DomainFailure` 코드/반환 규격과 두 담당자의 기능 파일·논리 인터페이스 경계 추가 |
| 일반 Auth 모델의 access token 노출 | UI/일반 도메인에는 `AuthSnapshot`만 제공하고 token은 Auth Repository/SDK 내부에 유지 |
| AudioChannel과 DB 환경설정 대응 누락 | `AudioPreferences` 네 필드, effects/voice의 `sfxVolume` 공유, mute/타이머의 세션 한정 상태 명시 |

제품 계약을 코드나 마이그레이션으로 적용하지 않았다. POC 코드·실행 경로·마이그레이션·테스트는 보존했다.

## 착수 범위와 차단 요소

최민은 합성 데이터로 인증 화면 상태, 선택형 사서 대화/안전 안내, 로컬 규칙 추천, 오디오 오류 UI를 시작할 수 있다. 노대영은 공간 좌표/충돌, 가상 카탈로그 탐색, 게스트 메모리 책장을 시작할 수 있다. 공동 도서 모델·오류 규격을 먼저 리뷰한 뒤 연결한다. 최초 파일 경계·Repository와 P0-01~12 완료 기준은 [팀 가이드](TEAM_DEVELOPMENT_GUIDE.md)에 있다.

실제 개인정보의 서버 저장을 차단하는 조건은 계약 승인, Keychain 실기기 저장/삭제, 로그아웃 뒤 access JWT의 민감 **읽기와 쓰기** 차단 방식, 동의 철회와 저장의 동시성, 대화 묶음 저장 원자성/부분 실패, 제품 DB GRANT/RLS 및 직접 Data API A/B 재검증이다. 출시 전에는 실제 발급 JWT 만료·계정 삭제, 사용자 전환 캐시/구독 정리, 로그·단말 캐시·백업 삭제 정책, 도서/음원 권리, 실제 iPhone 오디오·공간·설치 검증이 추가로 필요하다. 상세 권장안과 대안은 [보안 계약](SECURITY_CONTRACT.md) 및 [DB 계약](DATABASE_CONTRACT.md)에 둔다. 현재 POC의 로그아웃 후 JWT 잔여 접근은 **재현된 위험**이며 해결 완료가 아니다.

## POC와 제품 경계

제품 재사용 후보는 `SpaceModel`의 작은 이동 단계/충돌 검사와 앱 비활성화 입력 해제 패턴, `RecommendationEngine`의 검수·버전·제외 필터, `DialogueMachine`의 허용 전이, `AudioCoordinator`의 채널 직렬화·음소거다. 모두 제품 계약과 실제 콘텐츠·오류 상태에 맞춘 검증 뒤 재사용한다. 교체 대상은 POC 도형 화면/문자열 상호작용 ID, `PocBook`/가상 추천 이유와 임시 가중치, 버튼만 있는 안전 전환, `JustAudioPort.play()`의 비동기 오류 미전달, 10초 타이머, 테스트 계정/로컬 URL, `lib/poc`의 임시 진입 화면이다. POC 안전 버튼을 위기 표현 탐지로 간주하지 않는다.

기본 앱 시뮬레이터 번들에 `music.wav`, `nature.wav`, `page.wav`, `speech.wav` 네 POC 파일이 들어간 것을 확인했다. 이 파일은 검증용이며 제품 UI/콘텐츠에 노출하지 않는다. **출시 차단 게이트:** 제품 릴리스 준비 PR에서 POC runner와 에셋을 별도 개발용 하네스로 보존하고 제품 `pubspec.yaml`의 `assets/poc/audio/` 등록을 제거한 뒤 릴리스 빌드의 asset manifest/IPA에 네 WAV가 없는지 확인한다. 현재 POC 실행 경로는 그대로 유지한다. 별도 하네스 이동 방식은 두 담당자 합의 후 결정한다.

## 회귀 검증

| 검증 | 결과 |
|---|---|
| 기준 Git/변경 | 시작 HEAD `307dd6b62b2f8a0af1b55739f1009002e58f11d7`, `feature/foundation`, 시작 tree clean; 기존 POC 커밋 보존 |
| `dart format --output=none --set-exit-if-changed lib test` | PASS, 25파일 변경 0 |
| `flutter analyze` / `flutter test` | PASS, 이슈 0 / **25개** |
| `flutter build ios --simulator` | PASS, `Runner.app` 생성 |
| 기본 앱 실행/주요 경로 | PASS, iPhone 17 Pro iOS 26.5 시뮬레이터에서 `flutter run` 실행·첫 화면 시각 확인; 5개 메뉴 왕복과 오류/빈 상태는 `test/widget_test.dart` 검증. 시뮬레이터에서 각 메뉴 수동 탭은 NOT RUN |
| POC WAV 번들 | PASS, 빌드 `flutter_assets/assets/poc/audio/` 네 파일 확인 |
| 로컬 DB | PASS, link 없음과 포트 55321/55322 확인 후 **포근문고 로컬** `supabase db reset`에서 기존 마이그레이션·seed 재현; 다른 프로젝트/볼륨 대상 명령 미실행 |
| `supabase test db` / 기존 API / 확장 API | PASS, **18 pgTAP / 33 기존 API 기준선 / 133 확장 assertion**. 합성 계정만 사용 |
| `supabase db lint --schema public --fail-on error` / `supabase db advisors --type security --level warn` | PASS, 오류·경고 0. 제품 스키마 검증은 NOT RUN |
| 의존성·비밀·diff | `dart pub deps`와 lockfile에서 Flutter 3.47.2, Dart 3.13.2, 직접/전이 의존성 확인; 신규 설치·업데이트 없음. 전이 `shared_preferences_android 2.5.5`는 [공식 보안 공지](https://github.com/flutter/packages/security/advisories/GHSA-3hpf-ff72-j67p)의 수정 버전 2.3.4 이상. 변경 MD의 키/JWT 패턴 없음, `git diff --check` PASS. 전체 의존성 자동 취약점 스캔은 NOT RUN |

**권장 스택:** Flutter 3.47.2/Dart 3.13.2, iOS 우선, feature-first와 필요한 MVVM/Repository, Supabase/PostgreSQL/Auth/RLS, `supabase_flutter 2.18.3`, `just_audio 0.10.6`, `audio_session 0.2.4`, pgTAP, GitHub. Supabase 제품 채택은 로컬 POC 근거의 권장안이며 팀 최종 승인 전이다. `audio_service`·백그라운드 오디오는 P1 검증 대상으로 유지한다.

## 인계와 GitHub 반영

팀원 에이전트는 `AGENTS.md` → 제품 명세 → 이 보고서 → 네 계약 → [로컬 Supabase 재현](SUPABASE_LOCAL_SETUP.md) 순으로 읽는다. 두 담당자의 첫 작업과 PR 경계, 마이그레이션 직렬화 규칙은 [팀 가이드](TEAM_DEVELOPMENT_GUIDE.md)를 따른다. 이번 로컬 체크포인트를 리뷰한 뒤 권한 있는 팀원이 `feature/foundation`을 원격에 push하고 **`develop` 대상 PR**을 열어 상대 리뷰·CI·충돌을 확인한다. push/PR/merge/권한 변경은 이번 단계에서 하지 않는다.

**최종 로컬 커밋 SHA:** 이 보고서를 포함한 HEAD는 `git rev-parse HEAD`로 조회한다. 커밋은 자신의 전체 SHA를 본문에 포함할 수 없으므로 인계 응답에 실제 값을 기록한다. 지정 커밋 제목은 `chore: finalize engineering foundation and team handoff`다.

## 실기기 검증 체크리스트

- 최민: Keychain 저장/복원·로그아웃·A→B 전환 후 파일/캐시/로그 잔존, 실제 JWT 만료·계정 삭제, 동의 철회 경합, 대화 원자 저장·부분 실패.
- 최민: 음악/자연음/효과음 실제 청취, 음소거·중단·앱 비활성화/전화 인터럽트·AVAudioSession, 비동기 오류·자원 해제, 감소 애니메이션·Unicode 한글.
- 노대영: 여러 화면 비율에서 발 위치·충돌·이동 속도·장애물 우회·직접 메뉴, 기준 iPhone Profile FPS/메모리.
- 공동: 개발 서명·설치, 게스트/로그인 전체 여정, 검수 도서·음원 권리, 릴리스 asset manifest, Android/APK 제출 의무와 macOS iOS CI 전략. 기기/OS/빌드/재현 단계/PASS·FAIL·NOT RUN을 기록한다.
