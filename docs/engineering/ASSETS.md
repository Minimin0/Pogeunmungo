# 에셋 관리 계약

실제 에셋이 생길 때만 디렉터리를 만들고 `pubspec.yaml`에 등록한다. 도서 JSON은 `assets/data/books.reviewed.json`(번들 등록, 15권, 2026.12.05-v1)이다.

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
| `assets/images/characters/animation/frames/visitor/{idle,walk}_{down,left,right,up}/` | 내 캐릭터 4방향 대기 1장·걷기 6장(총 28장, 위 idle_up 포함). 대각선 프레임은 없어 대각선 이동은 좌우 프레임을 쓴다. 28장 SHA-256을 `Integration/RUNTIME_ASSET_MAP.csv`와 대조해 일치 확인 | MOTION_CANDIDATE |
| `assets/images/books/cover_01.png` ~ `cover_07.png` | 표지 이미지가 없는 도서의 대체 표지(D09) | DESIGN_APPROVED |
| `assets/images/characters/animation/frames/mongle/expression_neutral/00.png` | 몽글 사서 기본 표정 | MOTION_CANDIDATE |
| `assets/images/characters/animation/frames/mongle/expression_sad/00.png` | 읽기 실패 안내의 몽글 사서 | MOTION_CANDIDATE |

- 제작자·제작 도구: 팀 디자인 패키지의 기록을 따른다. 이 저장소는 확인하지 못했다.
- 사용 허락 범위·라이선스 증빙: **이 저장소에서 확인하지 못했다.** 팀 패키지는 "디자인 승인"이지 "릴리스 사용권 확인"이 아니라고 적고 있다. 최종 배포 전 최민·노대영이 증빙을 정리한다.
- 검수 담당: 디자인은 사용자 승인. 실기기 렌더링·메모리는 미검수.
- 보류 에셋(`Review_Hold`: 큰 창 휴식실·풍경·소품·메뉴)과 권리 미확인 후보는 앱에 넣지 않았다.

## Domain A 07 최종화: 몽글 프레임과 LP 레이어

2026-12-04 Downloads의 `Pogeunmungo_Team_Handoff_V2.zip`(568개 항목)을 압축 검사하고 패키지의 `SHA256SUMS.txt`로 원본 567개 파일을 검증했다. 몽글 원본 24프레임은 `Pogeunmungo_Assets/characters/animation/FRAME_MANIFEST.csv`의 각 SHA-256, 768×1024 크기, 발 피벗 `(384,972)`와 대조했다. 그중 현재 대화·공간에서 쓰는 22프레임만 동일 바이트로 등록했다. `expression_blink`와 `expression_surprise`는 현재 상태 연결이 없어 제품 번들에 넣지 않았다. `idle` 4장/360ms, `greet` 4장/220ms, `nod` 4장/220ms, `talk` 6장/150ms를 원본 매니페스트 간격으로 재생한다. 대표 프레임의 크기·피벗·외곽을 비교했으며 실제 iPhone 재생 품질과 메모리는 미검증이다.

LP 원본 7개는 `Pogeunmungo_Assets/ASSET_MANIFEST.csv`의 SHA-256과 대조했다. 현재 단일 LP 슬롯에 필요한 디스크 `lp_disc_base_3x.png`(360×360, SHA-256 `b82dafa09e0acbf3bd6fda45288bf8c376b020cfa936edab23adcb4bb11304b8`)와 라벨 `lp_label_01_3x.png`(120×120, SHA-256 `e7e9a29eed5a0f36f3d54b28b21acd859d923e3e171075c1dd079b756bd799e5`)만 `assets/images/ui/lp_player/`에 복사했다. 두 이미지는 독립 Flutter 레이어이며 실제 음악이 재생될 때만 회전한다. 라벨 02~06은 연결할 검증된 음악이 없어서 미등록이다.

이 패키지의 통합 선택 상태는 배포 사용권 증빙을 대신하지 않는다. 아트의 최종 출시 권리, LP 음악 및 효과음의 실제 청취 승인은 계속 대기한다. 원본 ZIP과 `Review_Hold`는 변경하거나 런타임에 포함하지 않았다.

## 나만의 방·함께 듣는 방 (2026-12-07, 노대영)

유저플로우 보드 `05_나만의_방`, `10_함께_듣는_방`(로컬 `design-local/flow/boards/`, 저장소 미포함)에 맞춰 사용자가 로컬에 만든 에셋을 복사해 등록했다. 파일은 변경하지 않았다.

| 앱 경로 | 용도 | 출처 상태 |
| --- | --- | --- |
| `assets/images/space/backgrounds/my_room_valley.png` | 나만의 방·함께 듣는 방 배경(큰 창, 계곡 보기) | 사용자 제작 로컬 에셋, **팀 승인 대기** |
| `assets/images/space/backgrounds/my_room_mountain.png` | 나만의 방 산 보기(F07) | 사용자 제작 로컬 에셋, **팀 승인 대기** |
| `assets/images/characters/visitors/v1~v5_*_down.png` | 함께 듣는 방 입장 시트(G01)의 방문객 5색(앞모습 대기 자세) |
| `assets/images/characters/visitors/v1~v5_*_up.png` | 함께 듣는 방 군중(G02~G05). 창을 향한 뒷모습 대기 자세 | 사용자 제작 로컬 에셋, **팀 승인 대기** |

- 앞의 "보류 에셋(`Review_Hold`: 큰 창 휴식실·풍경)" 항목과 같은 계열이다. 이번에는 사용자가 유저플로우에 포함해 쓰기로 해서 등록했다. 제작 도구·사용 권리 증빙은 이 저장소에서 확인하지 못했다. 최종 배포 전 최민·노대영이 증빙을 정리한다.
- 음원 6곡+자연음 3종은 `AUDIO_LICENSES.md` 참고(자체 합성).
