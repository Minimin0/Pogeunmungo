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

## Phase 1-C3 검증 전용 음원

`assets/poc/audio/`의 네 WAV는 `tool/generate_poc_audio.py`가 Python 표준 라이브러리로 직접 합성한 가상 신호다. 외부 녹음·샘플·저작물을 포함하지 않는다. 제작자: 포근문고 POC 작업. 사용 범위: 기술 검증 및 내부 시연. 최종 서비스 에셋으로 승격하지 않는다. 재생 품질과 실제 사용 권리는 제품용 음원 선택 시 다시 검수한다.

| 파일 | 생성 방식 | POC 용도 |
| --- | --- | --- |
| `music.wav` | 사인파 화음 | 반복 BGM 채널 |
| `nature.wav` | 결정적 저역 통과 잡음 | 합성 자연음 채널 |
| `speech.wav` | 짧은 합성 chirp | 사서 발화 효과음 |
| `page.wav` | 짧은 합성 잡음 | 페이지 넘김 ASMR 동기화 |
