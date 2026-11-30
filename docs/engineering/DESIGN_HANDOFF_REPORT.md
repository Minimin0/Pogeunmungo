# UI/UX V2.0 디자인 핸드오프 보고

**판정: V2.0 팀 내부 디자인 승인 완료(2026-12-01), PR 병합·Release 검증 진행 중.** 추가된 UI/UX 문서 ZIP의 원본 10개 파일을 등록하고 79장 화면·Registry·전환 명세를 교차 검증했다. 원본 ZIP에는 HTML 뷰어가 없어 로컬 참조 뷰어를 별도 작성했다. 작업 브랜치는 `feature/design-handoff`, 기준은 `develop`이다. [디자인 시작 안내](../design/README.md)를 팀의 공통 진입점으로 사용한다.

## 등록 파일과 검증

- 이번 추가 파일: `docs/design/USER_FLOW_V2.md`, `USER_FLOW_MAP.png`, `SCREEN_TRANSITIONS.md`, `SCREEN_REGISTRY.csv`, `UI_DESIGN_SYSTEM.md`, `FLUTTER_UI_SPEC.md`, `ASSET_MANIFEST.csv`, `REFERENCE_CONTACT_SHEET.jpg`, `DESIGN_REVIEW.html`. 원본 기준으로 `SCREEN_INVENTORY_V2.md`, `ASSET_GUIDE.md`를 교체했고, `README.md`, `DESIGN_QA_REPORT.md`, `DESIGN_VERSION.md`, 이 보고서와 `AGENTS.md`를 최신화했다.
- [QA 결과](../design/DESIGN_QA_REPORT.md): 문서 ZIP·화면 ZIP 무결성 PASS, Registry·전환·매니페스트 79개 ID 대응 PASS, PNG 79개 해시·1170×2532 PASS, 문서 링크 0개 누락, HTML/이미지 79개 로컬 HTTP 200 및 JS 구문 PASS. Chrome에서 A01 이미지 표시와 ID·한글 검색 동작 PASS. 실기기 시각 QA는 NOT RUN.
- 문서 ZIP SHA-256: `1f1640be9d814393e8ad22d1cfefbe924999bb2d7522328e234a4bfa681aac6e`. 원본 ZIP의 `DESIGN_REVIEW.html` 부재를 [README](../design/README.md)에 명시했다. Registry의 기존 54개 `reference`는 전달 당시 경로이며 신규 25개는 빈 값이므로, 뷰어는 화면 매니페스트 경로를 사용한다.
- 제공 ZIP SHA-256: `b7c09b9daf3a97fea2342c1c8066f89c9eefd795fa583d07395240a998a91545`. 원본 PNG를 수정하지 않았으며 ZIP은 일반 Git 커밋에 포함하지 않았다. 로컬 `.design-reference/design-v2.0/`에만 압축을 해제했고 Git 제외를 확인한다.
- 제품 정책 검토에서 G 공동 감상, H04 파일명의 AI 응답, H 안전 안내, F 타이머, I03/I04/K10 비활성 상태를 구현 주의 항목으로 표시했다. 상세 근거는 QA 문서에 둔다.

## Release와 팀원 사용

`design-v2.0` 태그와 Release는 작업 전 조회 시 모두 **없음**이었다. 이 PR의 develop 병합 커밋이 생기기 전에는 Release를 만들지 않는다. 현재 Release URL은 없다. 병합 후 담당자가 병합 SHA를 확인하고 아래 순서로 **Draft**를 만든 뒤 ZIP·체크섬을 검증해 발행한다. 기존 태그/Release가 그 사이 생기면 중단하고 비교하며 덮어쓰지 않는다.

```sh
git fetch origin
git rev-parse origin/develop
gh release view design-v2.0 --repo Minimin0/Pogeunmungo
git ls-remote --tags origin design-v2.0
gh release create design-v2.0 /path/to/Pogeunmungo_79_Individual_Screens.zip docs/design/SHA256SUMS.txt --repo Minimin0/Pogeunmungo --title 'Pogeunmungo UI/UX Design V2.0' --target <merged-develop-SHA> --draft --notes 'V2.0 design reference images; see docs/design/README.md for scope and limitations.'
gh release view design-v2.0 --repo Minimin0/Pogeunmungo --json tagName,isDraft,targetCommitish,assets,url
```

Draft의 target이 문서 PR 병합 커밋이고 두 첨부 파일의 이름·해시가 맞는지 확인한 뒤 발행한다. 발행 후 [다운로드 절차](../design/README.md)를 그대로 실행하고 공개 URL을 버전 문서에 기록한다. 팀원과 각 Codex는 디자인 README → 흐름·전환 → 화면 목록·QA → 화면별 PNG → 최신 제품·보안 명세 순서로 읽는다. 두 담당자가 화면 연결 구현 전에 원본 전환 명세를 교차 검토한다.

## 미제작·미확정

독립 배경, 사서/방문자 캐릭터, 가구, 스프라이트, 아이콘, 텍스처, 제품 음원은 이 ZIP에서 제품 에셋으로 추출·승인된 상태가 아니다([에셋 가이드](../design/ASSET_GUIDE.md)). 원본 문서와 HTML 참조 뷰어의 팀 내부 디자인 승인은 완료됐다. 실제 앱 실기기 검수, 접근성, 콘텐츠 권리 확인은 남아 있다. 제품 런타임 `assets/`와 `pubspec.yaml`은 수정하지 않았다.

## Git 기록

- 기존 자료 등록 커밋 SHA: `abcb5c0a64f136789a08397e2eeae9099946f8d7`. 이번 추가 커밋 SHA는 PR의 최신 커밋에서 확인한다(커밋이 자신의 SHA를 파일에 기록할 수 없음).
- PR: [#13 — docs: establish UI/UX design handoff v2.0](https://github.com/Minimin0/Pogeunmungo/pull/13), develop 대상. 두 담당자의 팀 내부 디자인 승인 완료; 2026-12-01 조회 시 GitHub 리뷰 기록 0건. GitHub 리뷰 승인과 팀 내부 합의를 구분한다.
