# V2.0 디자인 인계 QA

**판정: 문서·화면 ID·로컬 이미지 경로 검증 통과, 팀 내부 V2.0 디자인 승인 완료(2026-12-01).** GitHub 리뷰 승인과 제품·콘텐츠 검증은 별개다. 기준은 [제품 명세](../PRODUCT_SPEC_V2.md), [팀 합의](../engineering/FOUNDATION_REVIEW_DECISIONS.md), [보안 계약](../engineering/SECURITY_CONTRACT.md)이다.

| 검사 | 결과 | 근거 |
| --- | --- | --- |
| 문서 ZIP 무결성 | PASS | `Pogeunmungo_UIUX_Docs_V2.zip` `testzip()` 오류 0; SHA-256 `1f1640be9d814393e8ad22d1cfefbe924999bb2d7522328e234a4bfa681aac6e` |
| 화면 ZIP 무결성 | PASS | `Pogeunmungo_79_Individual_Screens.zip` `testzip()` 오류 0 |
| Registry·매니페스트·전환 명세 | PASS | 각 79개 고유 ID, 집합 동일, 동작·뒤로가기 명시 대상 286개 중 미등록 0; P0에서 P1/P2로 명시 진입 0 |
| 이미지·매니페스트 | PASS | 79개 경로 존재, PNG 1170×2532, SHA-256 79개 일치; 기존 54개는 이전 검증에서 별도 ZIP과 바이트 동일 |
| 문서 상대 링크 | PASS | `docs/design/*.md`의 로컬 링크 누락 0; 기존 화면 54개 인벤토리 링크를 실제 로컬 경로로 변경 |
| 뷰어 경로·구문 | PASS | HTML 및 79개 이미지 URL 로컬 HTTP 200, 이미지 MIME `image/png`, JavaScript `node --check` 통과 |
| 브라우저 육안 실행·검색 상호작용 | PASS | Chrome에서 로컬 HTML 실행, A01 썸네일 표시 확인, ID `A01` 검색 1/79, 한글 `서점` 검색 3/79 |
| 실기기 가독성·접근성·사용권 | NOT RUN | 설계 자료 검증이며 제품 UI·아트 승인이 아님 |

원본 Registry의 `reference`는 기존 54개에만 제공 당시 `references/original/...` 경로가 있고 신규 25개는 비어 있다. HTML 뷰어는 Registry의 ID·제목·우선순위와 79장 [화면 매니페스트](SCREEN_MANIFEST.csv)의 실제 경로를 ID로 결합한다. 제공 문서 ZIP에는 HTML 원본이 없으므로 저장소에서 작성한 뷰어다. 원본 PNG·흐름도·콘택트 시트는 변경하지 않았다.

기존 임시 인벤토리는 79개 수량만 요약했으나 새 원본은 각 ID의 담당·우선순위·처리와 화면 링크를 제공한다. 임시 에셋 가이드는 제품 에셋 경계만 설명했으나 새 원본은 제작 순서와 검수 기준을 포함한다. 임시 README·QA의 “문서 ZIP 미확보” 문구는 실제 수령 결과로 교체했다. 원본 README의 `references/original` 및 “GitHub 업로드 NOT RUN” 설명은 현 저장소 경로·PR 상태와 달라 그대로 사용하지 않았다.

## 제품 정책과 검토 대기 항목

- G01–G05 공동 감상 P2, D07–D08 이미지 저장 P1, D06 소셜 공감 승인 전 보류. 이 화면들이 존재해도 P0 구현 근거가 되지 않는다.
- H04 파일명의 AI 응답 실패는 외부 LLM 미사용 정책과 다르다. H01/H02는 자동 탐지 완성의 근거가 아니며 안내 연락처·문구 최신성 검증이 필요하다.
- F 계열 수면 타이머는 P1. I03/I04/K10/K11은 인증·계정 삭제의 실제 동작과 보안 게이트 통과 전 활성화하지 않는다.
- 신규 I–L의 정적 합성 시안과 `ASSET_MANIFEST.csv`의 18개 그룹은 최종 독립 에셋이 아니다. 실제 도서·음원·이미지 권리, 화면 문구·대비·터치 영역, Flutter 구현·실기기 시각 QA는 미완료다.

팀 내부 디자인 승인은 완료됐지만 실제 GitHub 리뷰 기록과 앱 구현·접근성·실기기 검증은 별도다. [README](README.md)에 로컬 이미지 설치 및 뷰어 사용법을 기록했다.
