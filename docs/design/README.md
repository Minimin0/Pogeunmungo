# 포근문고 UI/UX 개발 인계 V2.0

**상태: V2.0 팀 내부 디자인 승인 완료(2026-12-01).** GitHub PR 리뷰 승인 및 실제 앱·콘텐츠 검수와는 별개다. 화면 79개(기존 54개, 신규 25개)는 화면·상태·오버레이를 포함하며 Flutter 페이지 79개를 뜻하지 않는다. [제품 명세](../PRODUCT_SPEC_V2.md), [팀 합의](../engineering/FOUNDATION_REVIEW_DECISIONS.md), [보안 계약](../engineering/SECURITY_CONTRACT.md)이 제품 기능과 정책에 우선한다.

## 읽는 순서

1. [사용자 흐름](USER_FLOW_V2.md)과 [흐름도](USER_FLOW_MAP.png)
2. [화면 인벤토리](SCREEN_INVENTORY_V2.md), [전환 명세](SCREEN_TRANSITIONS.md), [화면 Registry](SCREEN_REGISTRY.csv)
3. [디자인 시스템](UI_DESIGN_SYSTEM.md), [Flutter UI 규격](FLUTTER_UI_SPEC.md)
4. [에셋 가이드](ASSET_GUIDE.md), [에셋 매니페스트](ASSET_MANIFEST.csv), [QA 결과](DESIGN_QA_REPORT.md)
5. [오프라인 화면 뷰어](DESIGN_REVIEW.html)와 [참조 콘택트 시트](REFERENCE_CONTACT_SHEET.jpg)

`USER_FLOW_V2.md` 등 열 개 문서는 전달된 `Pogeunmungo_UIUX_Docs_V2.zip`에서 등록했다. 원본 ZIP에는 `DESIGN_REVIEW.html`이 없어서 이 저장소의 [화면 매니페스트](SCREEN_MANIFEST.csv)와 Registry로 간단한 참조 뷰어를 별도 작성했다. 원본 문서는 현재 저장소의 로컬 이미지 위치에 맞게 상대 링크와 줄바꿈만 조정했다. Registry의 `reference` 열은 제공 당시의 `references/original/...` 경로를 보존하며, 신규 I–L 25개는 빈 값이다. 79개 실제 PNG 경로·해시는 `SCREEN_MANIFEST.csv`가 기준이다.

## 79개 이미지 설치

이미지 ZIP은 Git에 넣지 않는다. [design-v2.0 Release](https://github.com/Minimin0/Pogeunmungo/releases/tag/design-v2.0)에서 `Pogeunmungo_79_Individual_Screens.zip`을 받는다. SHA-256은 [체크섬](SHA256SUMS.txt)으로 확인한다. 저장소 루트에서:

```sh
mkdir -p .design-reference/downloads
gh release download design-v2.0 --repo Minimin0/Pogeunmungo --pattern 'Pogeunmungo_79_Individual_Screens.zip' --dir .design-reference/downloads
cd .design-reference/downloads
shasum -a 256 -c ../../docs/design/SHA256SUMS.txt
cd ../..
python3 -m zipfile -e .design-reference/downloads/Pogeunmungo_79_Individual_Screens.zip .design-reference/design-v2.0
```

별도 전달받은 같은 해시의 ZIP은 마지막 명령의 입력 경로만 바꿔 압축을 푼다. 이미지 위치는 저장소 루트의 `.design-reference/design-v2.0/` 뒤에 매니페스트 `path`를 붙인다. 예: `.design-reference/design-v2.0/screens/A/A01_최초_앱_실행.png`. 이 폴더는 Git에서 제외하며 앱 런타임 `assets/`와 분리한다. 압축 해제 후 `docs/design/DESIGN_REVIEW.html`을 브라우저에서 열어 ID·제목으로 검색할 수 있다. 이미지가 없으면 카드에 경로 안내가 표시된다.

## 구현 경계

- 노대영: A/B/E/D/J, 공간·카탈로그·책장 및 관련 UI. 최민: I/C/F/K/L01/L03/H01/H02/H04, 인증·대화·추천·휴식·개인정보 UI. J05·L02와 전역 오류·종료는 함께 검토한다.
- 화면 ID는 라우트 이름이 아니다. 최신 공통 모델·라우팅 계약을 재사용한다.
- 전체 화면 PNG를 앱 UI로 사용하지 않는다. Flutter 위젯과 권리가 확인된 독립 에셋으로 구현한다. [에셋 매니페스트](ASSET_MANIFEST.csv)는 생산 제안이며 실제 파일 목록이 아니다.
- G01–G05는 P2, D07–D08은 P1, D06은 승인 전 보류다. 안전 안내 연락처 및 계정·개인정보 동작은 해당 검증 게이트를 통과해야 한다.
