# PR #1 리뷰 노트 · 노대영

대상: [Pull Request #1 — Establish iOS engineering foundation](https://github.com/Minimin0/Pogeunmungo/pull/1) (`feature/foundation` → `develop`, Draft)
검토 문서: `PHASE_1E_FINAL_REVIEW`, `TEAM_DEVELOPMENT_GUIDE`, `DOMAIN_CONTRACTS`, `DATABASE_CONTRACT`, `SECURITY_CONTRACT`
상태: **초안.** 아래 항목은 내 파트 관점의 확인·질문이며, 승인 의사표시가 아니다. 계약은 두 담당자 승인 전까지 확정이 아니다.

## 1. 내 파트에 직접 영향 주는 계약 — 확인 요청

| # | 문서 | 내용 | 확인 사항 |
|---|---|---|---|
| 1 | DOMAIN §도서 | `Book` 필드, UUID/날짜 규칙 | `publishedOn`·`isbn` 필수 여부 미확정. 카탈로그 JSON 스키마 작성 전에 결정 필요 |
| 2 | DOMAIN §도서 | 로컬 JSON ↔ 서버 `books` ID·버전 일치 시에만 서버 참조 | 카탈로그 버전 갱신 시 사용자에게 보여줄 UX(`catalogMismatch`) 정의 필요 |
| 3 | DOMAIN §책장 | 게스트 책장은 세션 메모리 한정, 로그인 시 자동 병합 금지 | 권장안 동의 여부. 대안(명시적 가져오기)은 P0 범위 밖으로 보류 제안 |
| 4 | DB §bookshelf_items | PK `(user_id, book_id)`, UPDATE 금지(삭제 후 재저장), 도서 FK RESTRICT | 비활성/버전 교체된 도서가 책장에 있을 때 표시 정책 필요 (DB는 "비활성 열람 정책 미확정") |
| 5 | DB §books | 일반 사용자는 SELECT만, 검수·활성 도서만 노출 | 게스트도 로컬 JSON으로 열람하므로 서버 books는 로그인 후 저장 검증용인지 명확화 |
| 6 | DOMAIN §공간 | 발 중심 좌표, viewport 변환, letterbox | 기준 월드 크기·기준 비율, 접근 영역 ID 목록을 첫 공간 PR에서 고정 제안 |
| 7 | TEAM §P0-03 | 여러 비율·실기기 Profile | "기준 iPhone 실기기 모델"이 열린 합의 항목. 내 기기 모델 확정 필요 |

## 2. 최민 파트와 맞닿는 접점 (조율 필요)

| 접점 | 내용 |
|---|---|
| 추천 → 도서 조회 | 추천이 `CatalogRepository.getById`를 호출. 반환 형식·오류를 첫 공동 PR에서 고정 |
| 추천 수락 → 책장 | 수락은 자동 보관 아님. 책장 저장은 별도 사용자 동작이며 `BookshelfRepository.save` 호출 |
| 로그아웃/계정 전환 | 최민 Auth 이벤트 수신 시 내 책장 캐시·구독을 비워야 함 (A→B 격리 테스트) |
| 사서 카운터 진입 | 공간 `interactionId`(언어 비의존 안정 ID)로 사서·서가 진입 이벤트 전달 |
| 공동 파일 | `lib/app/` 라우팅·테마, `lib/shared/` 오류·도서 모델, `pubspec.yaml`은 작성 전 공유 |

## 3. 리뷰 중 발견한 문서 간 차이 (사실만 기록)

- (정정) 로컬에 있던 제품 명세 원본 MD는 Android 우선이지만, PR #1의 `docs/PRODUCT_SPEC_V2.md`는 이미 iOS 우선으로 정리되어 있음을 확인했다(남은 Android 언급 2곳은 의도된 표기). 학교의 APK 제출 요구 여부만 별도 확인 대상.
- 전체 확인·합의 항목과 추천안은 [PR1_COMMENT_DRAFT.md](PR1_COMMENT_DRAFT.md)에 정리했다(게시 전 초안).
- 온보딩은 Supabase 로컬 환경을 팀원도 준비하도록 안내하나, 내 파트의 P0 초기(공간·카탈로그·게스트 책장)는 서버가 필요 없다.
- PR #1 변경 파일에 `assets/poc/audio/*.wav` 4개가 포함되고 제품 번들에 들어가 있다. PHASE_1E가 "출시 차단 게이트"로 명시했으므로 릴리스 전 제거 확인이 필요하다 (내 파트 직접 소관은 아님).

## 4. 승인 전 합의 요청 (열린 항목 중 내 파트 관련)

1. 도서 출판 정보 필수성, 실제 15권 검수·표지 권리
2. 게스트 책장 로그인 후 처리 방식
3. 비활성/교체 도서의 책장 표시 정책
4. 기준 iPhone 실기기 모델과 Profile 제출 형식
5. 첫 공동 PR 순서: 도서 모델·오류 규격(작은 선행 PR, 내가 작성하고 최민 리뷰)

## 5. 리뷰 진행 체크리스트

- [x] PR #1 변경 파일 목록 확인 (Draft, 리뷰·코멘트 0건)
- [x] 5개 문서 내 파트 관점 정독
- [ ] 로컬에서 `feature/foundation` 체크아웃 후 `flutter pub get` / analyze / test / iOS 시뮬레이터 빌드 재현 (NOT RUN)
- [ ] PR #1에 공식 리뷰 코멘트 작성 (사용자 확인 후)
- [ ] 계약 승인 여부 결정 (최민과 합의)
