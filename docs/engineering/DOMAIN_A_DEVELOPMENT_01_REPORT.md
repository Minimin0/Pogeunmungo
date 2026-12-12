# Domain A Product Development 01

판정: **로컬 제품 로직 개발 진행 가능 / 실제 개인정보 저장 및 출시 불가**.
2026-12-01 기준. 담당 최민. 작업 브랜치 `feature/domain-a-development-01`,
기준 `origin/develop` `8dd027c`. 이 문서는 [진행 현황](DOMAIN_A_PROGRESS.md),
[도메인 계약](DOMAIN_CONTRACTS.md), [DB 계약](DATABASE_CONTRACT.md),
[보안 계약](SECURITY_CONTRACT.md), [팀 가이드](TEAM_DEVELOPMENT_GUIDE.md)를 보완한다.

## 확인한 기준과 기존 구현

- [제품 명세](../PRODUCT_SPEC_V2.md), [Foundation 결정](FOUNDATION_REVIEW_DECISIONS.md),
  이전 Kickoff·Integration 01·02 보고서(각각 별도 로컬 worktree)를 확인했다.
  `Pogeunmungo_Team_Handoff.zip`은 Downloads의 원본 해시
  `f01e4e67d5f6e2878354ad8bcef0417694ab39430c03f0ad52a8efef28dc3c56`으로
  확인했다. 아트 파일은 변경하지 않았다.
- 최신 develop에는 원래 PR #2·#3이 이미 squash 병합돼 있다. Integration 02의
  #2 보완 `b9d84e5`와 #3 보완 `073ddbe`는 아직 그 HEAD에 없다.
  이 브랜치에 순서대로 cherry-pick해 각각 `13a3dfd`, `285faeb`을 만들었다.
  #3 보완은 #2 보완의 카탈로그·이유 타입에 의존한다. 팀원 검토 시 이 순서로
  분리 검토하고 공통 계약 변경을 합의해야 한다. 원본 PR/브랜치에 push하지 않았다.
- 초안 PR #6 인증 HEAD `d50adbc`와 #8 사서 HEAD `3aedcd4`를 로컬 merge
  `94064a5`, `2e53f9d`로 결합했다. #12 휴식·오디오 HEAD `6244d73`은
  코드·테스트 범위를 확인했으나 이번 브랜치에는 합치지 않았다.
- #6은 게스트·가입·로그인·세션 복원·로그아웃의 Repository/ViewModel/UI와
  가짜 저장소를 제공한다. #8은 선택형 대화·안전 안내·텍스트 애니메이션·
  발화 중단을 제공한다. #12는 합성 오디오 상태·타이머·휴식 화면을 제공하지만
  실음원 권리, 실제 iPhone 인터럽트 및 공통 SfxPlayer 연결은 남았다.
  이들 화면과 새 추천 엔진은 앱 루트의 실제 사용자 여정에 아직 연결되지 않았다.

## 이번 변경

| 영역 | 변경 | 검증 근거 |
| --- | --- | --- |
| 인증 | `AuthSnapshot.authenticated`의 사용자 ID를 정규 UUID로, 만료 시각을 UTC로 검증. 토큰을 도메인에 추가하지 않음 | 잘못된 ID·로컬 시간대 거부 테스트 |
| 사서 | 감정·휴식 선택값을 공통 taxonomy slug에 맞춰 검증. 종료 후 명시적 재시작 시 선택값 초기화. 안전 안내 후 일반 전이 차단 유지 | 상태 전이·거부·재시작·위젯 테스트 |
| 추천 | 공통 `Book`·`BookReason` 사용. 버전 전체 일치, reviewed+active, 현재 감정·목적 부합, 제외 ID 적용. 기본 이유는 `ReasonSource.fallback`. 후보 소진/0점은 `Success(null)`, 버전 불일치는 `catalogMismatch` | 합성 도서 5개 테스트 |

추천 선정은 현재 **카탈로그 순서에서 첫 부합 도서**다. 고정 점수나 최종
가중치를 확정하지 않았다. 실제 도서 검수와 품질 평가 후 순위 정책을 팀이
결정해야 한다. 사용자 과거 대화는 입력으로 사용하지 않는다.

기능별 로컬 커밋: 인증 `0e31256`, 사서 `7b25233`, 추천
`d55e60b97f4e17ad0d37dec1c19e5431470c3682`. 보고서 작성 시점의
코드 HEAD는 마지막 추천 커밋이다.

변경 파일: `lib/features/auth/domain/auth_snapshot.dart`,
`lib/features/librarian/domain/dialogue_machine.dart`,
`lib/features/recommendation/domain/recommendation_engine.dart`,
`test/features/auth/auth_view_model_test.dart`,
`test/features/librarian/dialogue_machine_test.dart`,
`test/features/librarian/librarian_page_test.dart`,
`test/features/recommendation/recommendation_engine_test.dart`,
`docs/engineering/DOMAIN_A_PROGRESS.md`, 이 보고서.

## 검증

| 검사 | 결과 |
| --- | --- |
| `dart format` 변경 Dart 파일 | PASS |
| `flutter analyze` | PASS, 이슈 0 |
| `flutter test` 전체 | PASS, 574개 통과·1개 skip. 결합 직후 기준선 567개 통과·1개 skip보다 7개 증가; 기존 143개 통합 기준선 포함 |
| Auth·사서·추천 대상 테스트 | PASS, 18개 통과·로컬 Auth 통합 1개 skip |
| `flutter build ios --simulator --debug` | PASS, Runner.app 생성 |
| iPhone 17 Pro 시뮬레이터 앱 설치·실행·진입 화면 | PASS, 프로세스 시작 및 진입 화면 캡처 확인 |
| `git diff --check` | PASS |
| 실제 Supabase A/B Data API, RLS, JWT 잔여 효력 | NOT RUN |
| Keychain 실기기 저장/삭제, 실제 iPhone 오디오 인터럽트 | NOT RUN |

## 차단 요소와 다음 변경 단위

1. **공통 계약 리뷰:** develop의 `LocalCatalogRepository.list/getById`는
   Integration 02의 공개 정책과 달리 미검수 도서도 반환한다. 현재
   `CatalogViewModel`은 별도로 필터링하지만 Repository 경계의 보장은 아니다.
   또한 BookCard ViewModel에는 원문 이유/boolean 생성 경로가 남아 있다.
   Domain B 소유 파일이므로 이 브랜치에서 임의 변경하지 않았다. #2 보완
   → #3 보완 순서로 상대 담당자 검토 및 적용이 필요하다.
2. **인증/개인정보:** `supabase_flutter` 기본 세션 지속 저장은
   SharedPreferences 기반이며 Keychain 실기기 검증을 통과하지 않았다.
   로그아웃 뒤 기존 access JWT가 만료까지 유효한 위험, 읽기·쓰기 세션 검사,
   계정 전환 캐시/구독 소거, 동의 철회 경합·원자 저장·삭제/백업 한계는 미해결이다.
   [Supabase 세션 문서](https://supabase.com/docs/guides/auth/sessions)와
   [로그아웃 문서](https://supabase.com/docs/guides/auth/signout)를 기준으로
   제품 보안 게이트를 별도 검증한다. 실제 개인정보를 서버에 저장하지 않는다.
3. **연결 작업:** 인증 화면/사서 화면/추천 결과를 공통 라우트와 실제 카탈로그에
   연결하고, 늦은 비동기 응답이 계정 전환 뒤 표시되지 않도록 테스트한다.
   미검수 합성 도서는 공개 번들에 넣지 않는다.
4. **후속 독립 단위:** 개인 기록은 동의·중복·사용자 소유권·제품 DB 단일 작성자
   정책 합의 후 별도 브랜치에서 진행한다. #12 오디오는 SfxPlayer, 권리 검수,
   lifecycle·실기기 청취를 별도 변경 단위로 검증한다.

원격 병합·push, 팀원 브랜치 수정, 제품 DB 적용, 신규 패키지 설치는 수행하지 않았다.
