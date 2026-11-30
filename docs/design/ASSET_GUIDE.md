# 디자인 참조와 제품 에셋의 경계

`docs/design/`은 문서와 메타데이터, `.design-reference/design-v2.0/`은 Git에서 제외한 고해상도 화면 참고용이다. 79개 전체 화면 PNG나 ZIP을 Flutter `assets/` 또는 `pubspec.yaml`에 등록하지 않는다. 제공된 ZIP은 독립 배경·캐릭터·가구 레이어를 포함한 제품 에셋 묶음이 아니다([원본 안내](SOURCE_README.md)).

제품용 파일이 권리·사실·성능 검수를 거쳐 제작되면 다음 경로를 사용한다. 현재 빈 경로를 만들거나 `pubspec.yaml`에 등록하지 않는다.

```text
assets/
├── backgrounds/
├── characters/
│   ├── librarian/
│   └── visitor/
├── furniture/
├── sprites/
├── icons/
├── textures/
├── audio/
└── poc/
```

`assets/poc/`은 기존 검증 경로이며 그대로 보존한다. 제품 구현 시 공간은 분리된 배경·가구·캐릭터 에셋과 Flutter 위젯으로 구성한다. 실제 제품 파일의 출처·사용권·담당자·버전을 추적할 `ASSET_MANIFEST.csv` 원본은 현재 미확보 상태다. 파일이 없는 에셋을 매니페스트에 등록하지 않는다.
