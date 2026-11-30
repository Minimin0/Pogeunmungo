# 노대영 파트 가이드 · 공간 및 콘텐츠 도메인

> 작성 기준: iOS 온보딩 가이드, 제품 명세 V2.0 §19–21, PR #1(`feature/foundation`)의 팀 개발 계약.
> 이 문서는 **노대영 개인 작업 안내**이며 공통 계약(도메인·DB·보안)을 변경하지 않는다. 계약이 바뀌면 PR #1 계약 문서가 기준이다.

## 1. 담당 범위

| 영역 | Flutter UI | 핵심 로직 및 데이터 |
|---|---|---|
| 공간 (P0-03) | 서점 입장, 서점 메인, 아바타·조이스틱, 감정 서가 | 발 기준 좌표 이동, 충돌·접근 판정, 깊이 정렬·원근감 |
| 도서 (P0-06) | 도서 검색, 열람 책상, 책 카드, 카드 인터랙션 | 도서 모델, 검수 카탈로그 JSON, 검색·필터 |
| 책장 (P0-08) | 나만의 책장 | 개인 책장 Repository, 게스트 메모리 책장, 로그인 시 서버 연동 |
| P1 | 도서 카드 이미지 저장·공유 (P1-07) | P0 안정화 이후 |

최민 담당(인증, 사서 대화, 추천, 오디오, 대화 기록)에는 손대지 않는다. 호출만 필요하면 인터페이스 계약으로 연결한다.

## 2. 파일 경계 (PR #1 TEAM_DEVELOPMENT_GUIDE 기준)

| 구분 | 경로 |
|---|---|
| 내 소유 | `lib/features/space/`, `lib/features/catalog/`, `lib/features/bookshelf/` 및 `test/features/` 하위 동일 경로 |
| 내가 작성 주도, 상대 리뷰 | 도서 모델, 카탈로그 JSON·ID·버전 |
| 공동 (사전 공유·상호 리뷰) | `lib/app/`, `lib/shared/`, `supabase/migrations/`, `supabase/tests/`, `pubspec.yaml` |
| 건드리지 않음 | `lib/features/auth|librarian|recommendation|rest|audio/`, `lib/poc/`, `test/poc/`, `assets/poc/` (검증 전용, 제품 코드에서 import 금지) |

논리 인터페이스(승인 대기 제안): `CatalogRepository.list/getById/catalogVersion`, `BookshelfRepository.list/save/remove`. 반환은 성공 값 또는 `DomainFailure`.

## 3. 내 작업의 계약 요약

- **Book**: `id`는 소문자 하이픈 UUID, `catalogVersion`·`reviewStatus`·`isActive` 필수, 목록 4종(themes/restGoals/genres/keywords)은 빈 값·중복 검증. 로컬 JSON과 서버 `books`의 ID·버전이 일치할 때만 서버 참조를 쓴다.
- **BookshelfItem**: 게스트 = `userId=null`, 앱 세션 메모리 한정(자동 병합 금지, 권장안). 로그인 = `(userId, bookId)` 고유, 중복 저장은 `conflict`, 삭제는 연결만 제거. 추천 수락은 자동 보관하지 않는다.
- **공간**: `WorldPoint`(기준 월드 좌표) ↔ `ScreenPoint`(viewport 픽셀) 변환에서 letterbox·클램프 명시. 캐릭터 좌표는 **발 중심**, 깊이 정렬은 발 y, 동률 순서 고정. 직접 메뉴는 이동·장애물과 무관하게 접근 가능. 앱 비활성화 시 입력 해제.
- **오류**: `invalidInput|unauthenticated|forbidden|consentRequired|catalogMismatch|conflict|networkUnavailable|storageFailure|audioFailure|unknown`. 토큰·원문을 메시지에 넣지 않는다.

## 4. 착수 게이트

| 게이트 | 상태 |
|---|---|
| GitHub 저장소 접근 (WRITE) | 확인됨 |
| 로컬 환경 검증 | 아래 §5 참고 (Supabase CLI·Docker 미완) |
| Foundation 통합 (`feature/foundation` → `develop`) | **PR #1 Draft, 미병합** — 병합 전 기능 브랜치 분기 금지 |
| 도메인·DB·보안 계약 승인 | 팀 승인 대기 |
| 공통 도서 모델·오류 규격 | 첫 공동 PR에서 고정 예정 |

게이트 이전에는 환경 진단, 문서 리뷰, 합성 데이터 설계만 수행한다. 합성 데이터 기반 공간·카탈로그·게스트 책장 개발은 Foundation 병합 후 즉시 착수 가능하다(PHASE_1E 판정). 실제 도서 공개와 서버 개인 데이터 쓰기는 도서 ID/버전·권리, RLS/GRANT 승인 후에만 한다.

## 5. 로컬 환경 점검 결과 (2026-11-30, 본인 Mac)

| 항목 | 결과 | 비고 |
|---|---|---|
| Mac / OS | PASS · Apple Silicon arm64, macOS 26.7.3 | 기준 26.6.2보다 높음, 문제 없음으로 보임 |
| Flutter / Dart | PASS · 3.47.2 stable / 3.13.2 | 기준과 일치 |
| Xcode | PASS · 27.2 (27B52) | 기준과 일치 |
| iOS 시뮬레이터 | PASS(기기 존재) · iOS 26.5 런타임, iPhone 17 Pro 등 | 부팅·`flutter devices` 인식은 NOT RUN |
| CocoaPods | PASS · 1.17.0 | UTF-8 locale 경고만 있음 |
| Git / GitHub CLI | PASS · git 2.54.0, gh 인증 정상 | |
| Supabase CLI | **FAIL · 미설치** | 필요 시 `brew install supabase/tap/supabase` (승인 후) |
| Docker | **WARN · Docker Desktop 설치됨, 데몬 미실행** | OrbStack 미설치. Docker Desktop 실행 또는 OrbStack 중 택일 |
| 앱 빌드 (`flutter build ios --simulator`) | NOT RUN | Foundation 체크아웃 후 수행 |

내 파트(공간·카탈로그·게스트 책장)는 Supabase 없이도 시작할 수 있다. 서버 책장 연동 단계에서 Supabase CLI·Docker가 필요하다. `supabase db reset`은 포근문고 로컬 스택에서만 실행한다.

## 6. 내 파트 검증 기준 (실기기 포함)

- 화면 비율별 발 위치, 충돌, 이동 속도, 장애물 우회, 직접 메뉴 접근
- 앱 비활성화 시 입력 해제
- 검수 도서 조회, 없는 도서 처리, 버전 불일치 처리
- 책장: 게스트 종료 시 소멸, 중복 저장 `conflict`, 삭제, A/B 계정 격리
- 기준 iPhone 실기기 Profile FPS·메모리 (P0 공간 통합 시)
- PR마다 `dart format`, `flutter analyze`, 해당 `flutter test`, iOS 시뮬레이터 빌드 결과와 PASS/FAIL/NOT RUN 기록

## 7. 코딩 에이전트용 지시 (내 파트 한정)

```text
너는 포근문고 노대영 파트의 Flutter 개발 에이전트다.
읽는 순서: AGENTS.md → docs/PRODUCT_SPEC_V2.md → docs/engineering/PHASE_1E_FINAL_REVIEW.md
→ DOMAIN_CONTRACTS / DATABASE_CONTRACT / SECURITY_CONTRACT → TEAM_DEVELOPMENT_GUIDE
→ docs/team/noh-daeyoung/PART_GUIDE.md

범위: lib/features/space, catalog, bookshelf 및 대응 test. 공동 파일은 변경 전 목적·호출자를 공유한다.
금지: 최민 파트 파일 수정, lib/poc import, flutter create, supabase init/reset/link/push 임의 실행,
main/develop 직접 커밋, force push, 승인 없는 commit/push/PR/merge,
새 패키지·기능 임의 추가, 실행하지 않은 테스트를 성공으로 보고.
Foundation이 develop에 병합되고 담당 기능·브랜치가 확정되기 전에는 기능 구현을 시작하지 않는다.
```
