# UI/UX V2.0 디자인 핸드오프 보고

**판정: 조건부 등록.** 79장 화면 ZIP과 메타데이터는 검증했으나 UI/UX 문서 ZIP, SCREEN_REGISTRY, 원본 HTML 뷰어가 없어 최종 디자인 계약과 전이 승인은 불가하다. 작업 브랜치는 `feature/design-handoff`, 기준은 `develop`이다. [디자인 시작 안내](../design/README.md)를 팀의 공통 진입점으로 사용한다.

## 등록 파일과 검증

- 변경 파일: `AGENTS.md`, `.gitignore`, `docs/design/README.md`, `SCREEN_INVENTORY_V2.md`, `ASSET_GUIDE.md`, `DESIGN_VERSION.md`, `DESIGN_QA_REPORT.md`, 줄바꿈만 정규화한 `SCREEN_MANIFEST.csv`, 원본 `SOURCE_README.md`, `SHA256SUMS.txt`, 이 보고서.
- [QA 결과](../design/DESIGN_QA_REPORT.md): ZIP 무결성 PASS, 79 PNG/79 매니페스트 ID 대응 PASS, 중복·누락 0, 79개 1170×2532 및 PNG SHA-256 PASS, 기존 54장 원본 바이트 동일 PASS. Registry 대조·HTML 뷰어 실행·실기기 시각 QA는 NOT RUN.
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

Draft의 target이 문서 PR 병합 커밋이고 두 첨부 파일의 이름·해시가 맞는지 확인한 뒤 발행한다. 발행 후 [다운로드 절차](../design/README.md)를 그대로 실행하고 공개 URL을 버전 문서에 기록한다. 팀원과 각 Codex는 디자인 README → 화면 목록·QA → 화면별 PNG → 최신 제품·보안 명세 순서로 읽는다. 원본 `USER_FLOW_V2.md`와 `SCREEN_TRANSITIONS.md`가 입수되면 화면 연결 구현 전에 교차 검토한다.

## 미제작·미확정

독립 배경, 사서/방문자 캐릭터, 가구, 스프라이트, 아이콘, 텍스처, 제품 음원은 이 ZIP에서 제품 에셋으로 추출·승인된 상태가 아니다([에셋 가이드](../design/ASSET_GUIDE.md)). 원본 UI 문서 ZIP 및 `SCREEN_REGISTRY.csv`, 화면 전이, 디자인 시스템, Flutter UI 규격, 에셋 매니페스트, HTML 뷰어가 없다. 제품 런타임 `assets/`와 `pubspec.yaml`은 수정하지 않았다.

## Git 기록

- 자료 등록 커밋 SHA: `abcb5c0a64f136789a08397e2eeae9099946f8d7`.
- PR: [#13 — docs: establish UI/UX design handoff v2.0](https://github.com/Minimin0/Pogeunmungo/pull/13), develop 대상 초안. 두 담당자의 디자인 검토 전 병합하지 않는다.
