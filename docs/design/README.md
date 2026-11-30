# 포근문고 UI/UX 디자인 참조 V2.0

**상태: 화면 이미지 79장 검증 완료, 원본 UI/UX 문서 ZIP 미확보, 팀 디자인 승인 대기.** 이 폴더는 [제품 명세](../PRODUCT_SPEC_V2.md)와 [팀 합의](../engineering/FOUNDATION_REVIEW_DECISIONS.md)를 대체하지 않는다. 실제 화면은 Flutter 위젯과 권리가 확인된 독립 에셋으로 구현한다.

## 확인된 자료

- [SCREEN_MANIFEST.csv](SCREEN_MANIFEST.csv): 제공된 ZIP의 화면 ID·경로·해상도·PNG SHA-256. Git 검사에 맞춰 줄바꿈만 CRLF에서 LF로 정규화했다. `SCREEN_REGISTRY.csv`가 아니다.
- [SOURCE_README.md](SOURCE_README.md): 79장 ZIP에 포함된 원문 안내. 내용은 수정하지 않았다.
- [SCREEN_INVENTORY_V2.md](SCREEN_INVENTORY_V2.md): 원본 매니페스트에서 검증한 범위 요약.
- [DESIGN_QA_REPORT.md](DESIGN_QA_REPORT.md): 무결성, 제품 정책 차이, 누락 문서와 미실행 검증.
- [DESIGN_VERSION.md](DESIGN_VERSION.md), [SHA256SUMS.txt](SHA256SUMS.txt): 버전과 배포용 ZIP 체크섬.
- [ASSET_GUIDE.md](ASSET_GUIDE.md): 참조 이미지와 제품 에셋의 경계.

`Pogeunmungo_UIUX_Docs_V2.zip`과 선택 자료 `Pogeunmungo_UIUX_Handoff_V2.zip`은 확인되지 않았다. 따라서 `USER_FLOW_V2.md`, `USER_FLOW_MAP.png`, `SCREEN_TRANSITIONS.md`, `SCREEN_REGISTRY.csv`, `UI_DESIGN_SYSTEM.md`, `FLUTTER_UI_SPEC.md`, `ASSET_MANIFEST.csv`, `DESIGN_REVIEW.html`은 원본으로 등록하지 않았다. 화면 전이·디자인 토큰·개별 에셋의 최종 근거가 필요하다.

## 화면 이미지 받기

79장 ZIP은 Git에 넣지 않는다. `design-v2.0` Release는 **문서 PR 병합 후 발행 예정**이며 현재 다운로드 URL이 없다. 발행 전에는 담당자가 별도 전달한 동일 SHA-256 ZIP만 사용한다. Release 발행 후 저장소 루트에서:

```sh
mkdir -p .design-reference/downloads
gh release download design-v2.0 --repo Minimin0/Pogeunmungo --pattern 'Pogeunmungo_79_Individual_Screens.zip' --dir .design-reference/downloads
cd .design-reference/downloads
shasum -a 256 -c ../../docs/design/SHA256SUMS.txt
cd ../..
python3 -m zipfile -e .design-reference/downloads/Pogeunmungo_79_Individual_Screens.zip .design-reference/design-v2.0
```

이미지 경로는 저장소 루트 기준 `.design-reference/design-v2.0/` 뒤에 [매니페스트](SCREEN_MANIFEST.csv)의 `path`를 붙인다. 예: `.design-reference/design-v2.0/screens/A/A01_최초_앱_실행.png`. 이 디렉터리는 `.gitignore` 대상이며 Flutter 런타임 `assets/`와 분리된다. 현재 원본 HTML 뷰어가 없어 HTML 실행 검사는 **NOT RUN**이다.

## 구현 전에 확인할 것

1. [화면 목록](SCREEN_INVENTORY_V2.md)에서 ID와 `original_unchanged`/`new_reference_composite` 상태를 확인한다. 신규 25장은 정적 합성 시안이며 승인된 최종 에셋이 아니다.
2. [QA 보고](DESIGN_QA_REPORT.md)의 구버전 정책 표시를 읽고 [제품 명세](../PRODUCT_SPEC_V2.md)와 [보안 계약](../engineering/SECURITY_CONTRACT.md)을 우선한다. P1/P2를 P0 화면으로 구현하지 않는다.
3. 사용자 흐름·전이·토큰 원본이 들어오면 두 담당자가 검토한 별도 PR로 추가한다. 공통 디자인 변경은 교차 리뷰한다.
