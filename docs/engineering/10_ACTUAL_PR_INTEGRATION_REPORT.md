# 10. PR 통합 및 추천 이력 백엔드 검증

작성일: 2026-12-07 (Asia/Seoul)
기준: `origin/develop` `cb9261548d703a0fdf48404625dc8fccb1eb82a2`
검증된 통합 코드: `integration/domain-a-phase08` `cd4cb533a3b4c5ec771d0db87f3624fd20e7f1ef`

## 판정

**부분 완료.** #37과 #45는 검토·로컬 보안 검증 후 develop에 병합했다. #46은 #45 squash 병합으로 develop 대상 충돌이 발생해 병합하지 않았다. #47은 최신 develop과 합쳐 GitHub에서 병합 가능한 Draft 후보로 만들었지만, 상대 담당자 리뷰와 신규 에셋 권리·디자인 승인이 없어 병합하지 않았다. 추천 이력 서버 Repository는 #48 Draft PR로 분리했다. 운영 개인정보 저장은 비활성 상태다.

## PR 결과

| PR | 결과 | 근거·후속 조치 |
| --- | --- | --- |
| [#37](https://github.com/Minimin0/Pogeunmungo/pull/37) | MERGED `b1a873a4319d8fbfc0898a454db85b8564a984f4` | 사용자별 RLS, 활성 세션, 요청 멱등성, 응답 단회 전이, 도서·버전 제약을 검토. pgTAP 89/89 및 직접 API 17/17. 리뷰에서 pgTAP JWT 문맥을 잘못 지적한 부분은 [정정](https://github.com/Minimin0/Pogeunmungo/pull/37#issuecomment-7485649429). |
| [#45](https://github.com/Minimin0/Pogeunmungo/pull/45) | MERGED `cb9261548d703a0fdf48404625dc8fccb1eb82a2` | #42의 `effc42b`를 조상 커밋으로 포함함을 확인. 공간·오디오·도서 기능을 통합 후보에서 검증. |
| [#42](https://github.com/Minimin0/Pogeunmungo/pull/42) | CLOSED | #45에 포함된 중복 변경이므로 별도 병합하지 않음. |
| [#46](https://github.com/Minimin0/Pogeunmungo/pull/46) | OPEN, CONFLICTING | develop로 base를 바꿔 확인. #45 squash 이력 때문에 11개 파일에서 충돌. 팀원 원본 브랜치는 수정하지 않음. 최신 `9ce801e` 변경은 #47 후보에 포함됨. |
| [#47](https://github.com/Minimin0/Pogeunmungo/pull/47) | Draft, MERGEABLE | 최신 develop 병합 후 중복 `_cameraZoom` 선언 제거. 개인정보 fail-closed, Realtime 준비 신호, MyRoomPage 타이머, #46 변경 보존. 상대 담당자 리뷰와 에셋 승인 대기. |
| [#48](https://github.com/Minimin0/Pogeunmungo/pull/48) | Draft, MERGEABLE | #37 스키마를 사용하는 Supabase 추천 이력 Repository. 별도 브랜치 `feature/domain-a-recommendation-history-server`, 코드 SHA `c414764e434abee359febf611232d39291f21b29`. 운영 AppServices는 계속 메모리 이력을 사용. |

## 실제 구현과 보존

- #47 통합에서 #37 DB 파일을 반영하고 기존 #45/#46의 MyRoomPage, TogetherPage, LP/자연음, 공유 AudioController 및 최신 군중·시연 안내를 유지했다. 15/30/60분 타이머와 종료 시 오디오 중단·종료 시각 해제, 대화 저장 동의 fail-closed도 유지했다.
- #48의 `SupabaseRecommendationHistoryRepository`는 로그인 세션과 현재 사용자 일치 여부를 확인한다. 같은 `request_id`와 같은 도서·버전의 재시도만 성공 처리하고, 다른 내용은 충돌로 반환한다. 응답은 단회이며 서버 제약을 재사용한다. 로그아웃·계정 변경 중 늦은 응답은 적용하지 않는다. 감정·대화·추천 이유 원문을 저장하지 않는다.
- 게스트 추천 이력과 운영 경로는 기존 메모리 구현 그대로다. 운영 Supabase 마이그레이션 및 실제 개인정보 저장은 수행하지 않았다.

## 검증 증거

| 대상 | 실제 결과 |
| --- | --- |
| #47 최신 후보 `flutter analyze` | PASS, 0 issues |
| #47 최신 후보 전체 `flutter test` | 826 PASS / 0 FAIL / 3 SKIP |
| #47 최신 후보 iOS 시뮬레이터 Debug Build | PASS, `Runner.app` 생성 |
| 실제 제품 진입점 시뮬레이터 E2E | 게스트 1 PASS, 로컬 합성 계정 인증 1 PASS |
| 인증 E2E 최초 2회 | FAIL: 테스트 명령에 앱이 요구하는 `sb_publishable_` 키 대신 JWT 형식 anon 키를 전달해 `AuthPage`가 나타나지 않음. publishable key로 재실행해 PASS; 실패를 회귀 결과에서 제외하지 않음. |
| #37 로컬 pgTAP | 89/89 PASS. QA 전용 DB의 기존 도서 fixture를 격리한 테스트 사본 사용; 저장소 원본의 모든 fixture 상태를 동일하게 재현했다고 주장하지 않음. |
| 로컬 Auth/Data API | 71/71 PASS, 합성 계정 사용 |
| #37 추천 이력 직접 API | 17/17 PASS. A/B 소유권, anon 거부, 잘못된 버전·도서, 중복, 단회 응답, 로그아웃 후 이전 JWT 읽기·쓰기 차단 포함 |
| #47 두 세션 Realtime 동의 철회 | 1 PASS. 이번 단계에서 냉시작 3회 반복은 재실행하지 않음; 이전 Phase 09 결과와 구분. |
| #48 로컬 Flutter–Supabase 통합 | 1 PASS. A/B 격리, 재시도, 수락·거절, 계정 전환 중 지연 응답 폐기, 로그아웃 포함 |
| #48 전체 `flutter test` | 806 PASS / 0 FAIL / 4 SKIP. 추가 SKIP 1건은 로컬 환경 변수가 없는 기본 실행에서 새 통합 테스트가 건너뛰어진 것; 환경 변수 적용 별도 실행은 PASS. |
| `git diff --check`, 신규 파일 민감 정보 패턴 검사 | PASS |
| 실제 iPhone | NOT RUN: 연결 기기 없음 |

로그: `/private/tmp/pogeunmungo_10_phase10_candidate_analyze.log`, `_flutter.log`, `_ios.log`, `_guest.log`, `_auth_correct.log`, `_realtime.log`, `/private/tmp/pogeunmungo_10_pgtap_pr37_correct.log`, `_domain_a_api_qa.log`, `_recommendation_api.log`, `_repo_local.log`. 로그 경로는 로컬 임시 파일이며 Git에 포함하지 않았다.

## 병합 및 출시 차단

1. **#46:** 팀원 소유 브랜치에서 develop squash 이력에 맞는 비파괴적 재정렬 및 diff 재검토가 필요하다. 또는 #47이 최신 #46 변경을 포함한 단일 통합 PR이 되도록 팀과 합의하고 #46 중복 병합을 생략한다.
2. **#47:** 상대 담당자 코드 리뷰와 신규 이미지·음원 사용 권리 및 디자인 승인이 필요하다. 아직 Draft다.
3. **#48:** 상대 담당자 리뷰 후 개인정보 운영 저장 게이트와 연결 방식을 결정해야 한다. 현재 서버 Repository는 로컬 검증용으로 구현됐고 제품 운영 UI에는 연결하지 않았다.
4. **출시:** 실제 iPhone Keychain·AVAudioSession, 신규 음원 청취, 개인정보 보존·삭제 정책 및 운영 서버 보안 게이트가 미완료다.

다른 로컬 프로젝트와 운영 Supabase는 변경하지 않았다. QA 전용 Supabase 스택은 테스트 후 백업을 보존한 채 중지했고, 이번 단계의 `phase10-*` 합성 계정 8개를 삭제했다. 기존 Desktop 작업 트리의 미커밋 아트 파일은 그대로 보존했다.
