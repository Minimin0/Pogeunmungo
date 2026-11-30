# 2인 병렬 개발 계약 제안

**상태: 두 담당자 리뷰 방향 합의(22개 수용·3개 조건부), 세부 구현 계약/보안 정책 승인 대기.** [합의 기록](FOUNDATION_REVIEW_DECISIONS.md)을 참조한다. [제품 명세 §19–21](../PRODUCT_SPEC_V2.md), [도메인](DOMAIN_CONTRACTS.md), [DB](DATABASE_CONTRACT.md), [보안](SECURITY_CONTRACT.md) 계약을 참조한다. `develop`에서 `feature/*`, `fix/*`, `refactor/*`를 분기하고 PR 리뷰 후 통합한다. Foundation PR #1에서 문서 합의를 반영한 뒤 정식 리뷰/병합한다. 일반 기능 PR은 상대 리뷰 후 squash merge를 원칙으로 한다.

| 담당 | 독립 작업 범위 | 선행 의존성 | 완료 기준 |
|---|---|---|---|
| 최민 | 선택적 인증·계정, 사서 상태 머신/안전 안내, 현재 선택 기반 추천, 휴식·오디오 UI/로직 및 해당 Repository | 도서 ID·검수 태그/버전, 개인 데이터 DB·동의 정책, 오디오 에셋 권리 | 게스트 여정, A/B 세션 전환, 한 권 추천·재추천·소진, 안전 전환, 음소거/중단/오류의 단위·위젯·통합 테스트 |
| 노대영 | 2.5D 공간/아바타·상호작용, 검수 도서 카탈로그/탐색, 개인 책장 UI/Repository | 월드·발 좌표 계약, 도서 ID·버전, Auth 사용자 식별, 책장 DB/RLS | 화면 비율·충돌·직접 접근, 검수 도서 조회, 중복 저장/삭제, A/B 책장 격리, iPhone Profile 검증 |

## 공통 변경 책임

| 대상 | 작성 주도 | 합의·리뷰 규칙 |
|---|---|---|
| `lib/shared`, 앱 라우팅, 디자인 토큰 | 최초 필요 기능 담당 | 두 사람 리뷰; route/토큰 이름 변경은 호출자·테스트를 같은 PR에 포함 |
| 도서 모델·카탈로그 JSON/ID·버전 | 노대영 | 최민 추천 로직과 서버 FK 영향 리뷰; 검수 기록과 ID 매핑 확인 |
| DB 마이그레이션·RLS·GRANT | 기능 담당이 제안 | 두 사람 사전 승인; 새 마이그레이션만 추가, 기존 체크포인트 수정 금지; pgTAP+실제 Data API A/B 재현 |
| Auth/개인정보·동의·삭제 | 최민 | 노대영 책장 캐시/소유권 영향 리뷰; 로그아웃/전환 통합 테스트 |
| 오디오 채널·에셋·플랫폼 정책 | 최민 | 공간/사서 진입 이벤트를 쓰는 양쪽 코드 리뷰; 실기기 검증 기록 |

## 작업 순서와 PR 완료 기준

1. 두 담당자가 계약의 타입·ID·오류·RLS·동의/삭제 정책을 승인한다. 미합의 항목은 P0 구현 PR의 전제 조건으로 남긴다.
2. 노대영이 검수 카탈로그 ID/버전과 공간 좌표 계약을, 최민이 Auth 세션·안전/추천 계약을 독립 PR로 준비한다. 공통 라우팅·도서 모델·오류/분류/효과음 인터페이스는 노대영이 작은 선행 PR로 만들고 최민이 리뷰한다.
3. 제품용 DB 마이그레이션은 합의 뒤 단일 순서로 추가한다. 사용자 FK·복합 부모 FK·GRANT/RLS·동의 경합을 로컬 초기화에서 검증한다.
4. 기능별 PR은 `dart format`, `flutter analyze`, 해당 `flutter test`, DB 변경 시 마이그레이션 재현·pgTAP·A/B Data API, iOS 시뮬레이터 빌드 결과를 적는다. 실제 기기 검증이 필요한 항목은 기기·OS·재현 절차와 PASS/FAIL/NOT RUN을 명시한다. 테스트 수를 줄이거나 기존 POC 결과를 삭제하지 않는다.

PR 리뷰는 한 명 승인으로 끝내지 않고 작성자가 재현 가능한 근거를 첨부한다. 공통 계약 변경은 다른 담당자가 자기 호출자에 미치는 영향과 마이그레이션 호환성을 확인한다. 강제 푸시와 타인 변경 덮어쓰기는 금지한다. macOS iOS 빌드 CI와 Android/APK 제출 의무는 학교 요구를 확인한 뒤 결정한다.

## 파일·Repository 경계

| 담당 | 제품 파일 경계와 논리 인터페이스 |
|---|---|
| 최민 | `lib/features/auth/`, `librarian/`, `recommendation/`, `rest/`, `audio/` 및 해당 `test/features/`; `AuthRepository.current/changes/signIn/signOut`, `RecommendationService.recommend`, `RecommendationHistoryRepository.recordOffer/respond/list`, `ConversationRepository.save/delete/deleteAll`, `AudioController.play/pause/stop/dispose`. Auth 토큰은 Auth Repository와 SDK 내부에만 둔다. |
| 노대영 | `lib/features/space/`, `catalog/`, `bookshelf/` 및 해당 `test/features/`; `CatalogRepository.list/getById/catalogVersion`, `BookshelfRepository.list/save/remove`, 공간 이동·충돌 모델. 게스트 책장은 앱 세션 메모리에서 관리한다. |
| 공동 | `lib/app/` 라우팅·테마, `lib/shared/` 오류 반환/도서 모델, `supabase/migrations/`·`supabase/tests/`, `pubspec.yaml`. 작성 전에 변경 목적과 호출자를 공유하고 다른 담당자가 리뷰한다. 공통 오류는 [도메인 계약](DOMAIN_CONTRACTS.md)의 `DomainFailure`를 사용한다. |

위 인터페이스는 **서버 엔드포인트가 아닌 제품 코드 계약 제안**이다. 실제 시그니처·동기/비동기 형태와 세션 정책은 두 사람 승인 후 고정한다. `lib/poc/`, `test/poc/`, `assets/poc/`는 검증 전용으로 유지하고 제품 파일에서 import하지 않는다.

## 동시 착수와 선행 승인

최민은 합성 데이터로 인증 화면 상태·사서 선택 흐름·로컬 추천/오디오 오류 UI를, 노대영은 viewport 좌표·직접 메뉴·가상 카탈로그 탐색·게스트 메모리 책장을 **동시에** 개발할 수 있다. 실제 도서 공개·서버 개인 데이터 쓰기는 도서 ID/버전·권리, 동의/삭제, RLS/GRANT, 세션 정책 승인이 선행되어야 한다. 두 담당자는 공통 도서 모델과 오류 코드를 첫 공동 PR에서 고정한 뒤 교차 호출을 연결한다.

DB 마이그레이션은 `develop` 기준 최신 파일을 확인하고 담당 1명이 한 PR에서 새 파일로 추가한다. 상대는 같은 기간 DB 스키마 PR을 병렬 제출하지 않고 리뷰한다. 승인 후 로컬 DB 재현·pgTAP·직접 Data API 테스트를 실행한다. 충돌 시 새 마이그레이션으로 순서와 제약을 정리하며 기존 파일을 수정하지 않는다.

## P0 기능 완료 조건

| 기능 | 제품 완료 판정에 필요한 결과 |
|---|---|
| P0-01 기반 | 공통 오류·접근성·라우팅, iOS 빌드/실행, 포맷·분석·테스트 통과 |
| P0-02 게스트/로그인 | 선택적 로그인, 세션 복원·로그아웃·A/B 전환, 이전 사용자 데이터 제거 |
| P0-03 공간 | 발 기준 이동·충돌·직접 메뉴·비활성화 입력 해제, 여러 비율·실기기 Profile |
| P0-04 사서 | 허용/금지 전이·거절/종료·안전 안내, 일반 대화/발화 중단, 감소 애니메이션 |
| P0-05 추천 | 검수 활성 도서 한 권, 이유/태그 일치, 0점·빈 후보·버전 오류 |
| P0-06 탐색 | 검수 카탈로그 ID/출판 정보/권리 확인, 검색·열람·없는 도서 처리 |
| P0-07 재추천/이력 | 제안별 기록, 단회 수락/거절, 제외·소진·재시도 멱등성, 책장 독립 |
| P0-08 책장 | 게스트 세션 한정, 로그인 중복 방지·A/B 소유권·삭제 |
| P0-09 대화 저장 | 명시적 동의, 원자 저장·철회 경합·개별/전체 삭제·계정 삭제 및 RLS |
| P0-10~11 오디오 | 사용자 재생·음소거·볼륨, 채널 제어·오류·dispose, 권리·실기기 청취 |
| P0-12 안전/예외 | 위기 안내의 한계 표시, 일반 흐름 중단, 네트워크/빈 상태/접근성 |

## 로컬 재현과 실기기 담당

새 팀원/에이전트는 `AGENTS.md` → [제품 명세](../PRODUCT_SPEC_V2.md) → [Phase 1-E 판정](PHASE_1E_FINAL_REVIEW.md) → [도메인](DOMAIN_CONTRACTS.md)·[DB](DATABASE_CONTRACT.md)·[보안](SECURITY_CONTRACT.md) → 이 문서 순으로 읽는다. 저장소 체크아웃 후 설치 버전을 확인하고 `flutter pub get`, `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, `flutter build ios --simulator`를 실행한다. DB는 [포근문고 전용 로컬 재현 절차](SUPABASE_LOCAL_SETUP.md)에서 project ID와 포트를 먼저 확인하고 해당 스택만 시작한다. `supabase db reset`은 이 로컬 스택의 데이터를 삭제하므로 다른 프로젝트나 볼륨에는 사용하지 않는다. 이어 `supabase test db`, 기존/확장 Python API 테스트, `supabase db lint --schema public`, `supabase db advisors --type security`를 실행한다. 실제 키·토큰은 출력/커밋하지 않는다.

노대영은 공간 이동·충돌·깊이·화면 비율과 Profile FPS를 기준 iPhone 실기기에서 P0 공간 통합 시 검증한다. 최민은 Keychain 세션 저장/삭제·계정 전환, 오디오 청취/인터럽트/AVAudioSession과 안전 전환을 인증·오디오 통합 시 실기기에서 검증한다. 두 사람은 릴리스 후보에서 개발 서명·설치·전체 게스트/로그인 여정을 함께 재검증하고 기기/OS/빌드/결과를 PR에 기록한다.

## 열린 합의 항목

추천 가중치·0점 문구/동점, 실제 도서 검수·권리, 저장 동의 시 과거 메모리 대화 포함 여부·철회 시 기존 기록 삭제, 동시성 직렬화 경로, Keychain 플러그인/기존 세션 이관, JWT 잔여 효력 허용치, 계정 삭제 서버 권한 경로, 백업 보존, 오디오 인터럽트 재개·P1 백그라운드 패키지, 실기기 기준 모델과 제출 형식. 현재 승인된 것으로 표시하지 않는다.

## 리뷰 합의 적용

입장 화면·메모리 게스트 닉네임·공간/카탈로그/책장은 노대영, 로그인·회원가입·사서/추천/휴식·SfxPlayer 구현은 최민 담당이다. 공통 파일 변경은 작은 PR 및 상대 리뷰를 원칙으로 한다. 기준 월드·에셋 규격·서명은 후속 검증한다. P0의 세로 화면/로컬 검색/이동 범위·게스트 책장 전환 및 기타 25개 항목은 [합의 기록](FOUNDATION_REVIEW_DECISIONS.md)을 따른다.
