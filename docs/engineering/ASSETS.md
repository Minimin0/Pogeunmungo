# 에셋 관리 계약

실제 에셋이 생길 때만 디렉터리를 만들고 `pubspec.yaml`에 등록한다. 현재 등록된 이미지는 아래 "팀 통합 에셋" 표의 10개이고, 도서 JSON은 `assets/data/books.draft.json`(미등록, 초안)이다.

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

## Domain A 07 자체 합성 효과음 후보

`assets/audio/sfx/`의 여섯 WAV는 `tool/generate_product_sfx.py`가 Python 표준 라이브러리로 만든 사인파 기반 원본이다. 외부 게임 음원·녹음·샘플을 사용하지 않았다. 제작자: Domain A 개발(최민). 사용 범위: 내부 개발·시뮬레이터 검증. 원본 코드와 파일을 저장소에 보존한다. 효과음의 실제 청취 품질 및 최종 배포 승인은 **대기** 상태다. 음악·자연음은 이 파일들에 포함되지 않는다.

| 파일 | 연결 이벤트 | 상태 |
| --- | --- | --- |
| `mongle_speech.wav` | 사서 텍스트 발화 | 청취 검수 대기 |
| `door_bell.wav`, `door_close.wav` | 입장·퇴장 | 청취 검수 대기 |
| `card_appear.wav`, `page_turn.wav` | 추천 카드·재추천 | 청취 검수 대기 |
| `lp_start.wav` | 승인된 LP 음악이 연결될 때만 재생 | 휴식 음원·LP 에셋 대기 |

## 팀 통합 에셋 (Team Handoff V2, 2026-12-03)


`Pogeunmungo_Team_Handoff_V2`의 `Pogeunmungo_Assets`에서 **화면이 실제로 쓰는 파일만** 복사했다. 파일은 변경·재생성·확대하지 않았고, 복사 후 SHA-256이 `Integration/RUNTIME_ASSET_MAP.csv`와 일치함을 확인했다. 경로는 그 파일이 제안한 `proposed_runtime_path`를 그대로 썼다. 경로 규칙은 팀 합의 전 제안이므로 합의 결과에 따라 이동할 수 있다.

| 앱 경로 | 용도 | 출처 상태 |
| --- | --- | --- |
| `assets/images/space/backgrounds/reading_corner.png` | 책 카드·열람 책상 화면 배경(D01~D05, D09) | DESIGN_APPROVED |
| `assets/images/space/reading/open_book.png` | 열람 책상(D05) 펼친 책 장식(내용 없음). SHA-256 `56c30e36…74da7` | DESIGN_APPROVED |
| `assets/images/space/backgrounds/shop_empty.png` | 서점 메인(B01) 배경, `SpaceView.art`로 선택 사용. SHA-256 `35f65854…ff89` | DESIGN_APPROVED |
| `assets/images/characters/animation/frames/visitor/idle_up/00.png` | 내 캐릭터 대기 자세(방향 프레임 없음, 모든 방향에 사용). SHA-256 `2fe1fed8…57f6b0` | MOTION_CANDIDATE |
| `assets/images/books/cover_01.png` ~ `cover_07.png` | 표지 이미지가 없는 도서의 대체 표지(D09) | DESIGN_APPROVED |
| `assets/images/characters/animation/frames/mongle/expression_neutral/00.png` | 몽글 사서 기본 표정 | MOTION_CANDIDATE |
| `assets/images/characters/animation/frames/mongle/expression_sad/00.png` | 읽기 실패 안내의 몽글 사서 | MOTION_CANDIDATE |

- 제작자·제작 도구: 팀 디자인 패키지의 기록을 따른다. 이 저장소는 확인하지 못했다.
- 사용 허락 범위·라이선스 증빙: **이 저장소에서 확인하지 못했다.** 팀 패키지는 "디자인 승인"이지 "릴리스 사용권 확인"이 아니라고 적고 있다. 최종 배포 전 최민·노대영이 증빙을 정리한다.
- 검수 담당: 디자인은 사용자 승인. 실기기 렌더링·메모리는 미검수.
- 보류 에셋(`Review_Hold`: 큰 창 휴식실·풍경·소품·메뉴)과 권리 미확인 후보는 앱에 넣지 않았다.
