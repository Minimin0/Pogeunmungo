# 에셋 관리 계약

실제 에셋이 생길 때만 디렉터리를 만들고 `pubspec.yaml`에 등록한다. 현재 등록된 이미지·오디오·도서 JSON은 없다.

| 위치 | 용도 |
|---|---|
| `assets/images/space/` | 배경·가구·조명 레이어 |
| `assets/images/characters/` | 사서·방문객의 분리된 상태 이미지 |
| `assets/images/books/` | 권리 확인된 책 표지 |
| `assets/audio/music/` | 음악 |
| `assets/audio/nature/` | 자연음 |
| `assets/audio/sfx/` | 발화·책·공간 효과음 |
| `assets/data/books.json` | 검수 도서 카탈로그 후보 위치. ID·버전·서버 일치 규칙은 POC 후 합의 |

각 에셋을 추가할 때 같은 PR에 출처, 제작자, 사용 허락 범위, 라이선스 증빙 위치, 검수 담당자를 이 문서의 표 또는 별도 목록으로 기록한다. 권리 확인 전에는 앱에 포함하지 않는다. 실제 사용자 데이터와 비밀 키는 에셋으로 넣지 않는다.
