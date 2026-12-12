# 오디오 음원 출처와 라이선스

최종 갱신: 2026-12-07 (노대영, 도메인 B)

## 요약

| 파일 | 용도 | 출처 | 라이선스 | 상태 |
| --- | --- | --- | --- | --- |
| `assets/audio/sfx/footstep.wav` | 발걸음 | 자체 합성 | 제약 없음 | 확정 가능 |
| `assets/audio/sfx/page_turn.wav` | 책장 넘김 | 자체 합성 | 제약 없음 | 확정 가능 |
| `assets/audio/sfx/card_appear.wav` | 카드 등장 | 자체 합성 | 제약 없음 | 확정 가능 |
| `assets/audio/sfx/shelve_book.wav` | 책 보관 | 자체 합성 | 제약 없음 | 확정 가능 |
| `assets/audio/sfx/door_bell.wav` | 출입문 종 | 자체 합성 | 제약 없음 | 확정 가능 |
| `assets/audio/sfx/door_close.wav` | 문 닫힘 | 자체 합성 | 제약 없음 | 확정 가능 |
| `assets/audio/sfx/lp_start.wav` | LP 시작 | 자체 합성 | 제약 없음 | 확정 가능 |
| `assets/audio/music/shop_bgm.wav` | 서점 BGM | 자체 합성 | 제약 없음 | **임시** (최종곡으로 교체 가능) |
| `assets/audio/music/librarian_bgm.wav` | 사서 BGM | 자체 합성 | 제약 없음 | **임시** |
| `assets/audio/music/rest_music.wav` | 휴식 음악 | 자체 합성 | 제약 없음 | **임시** |
| `assets/audio/music/rest_nature.wav` | 휴식 자연음(빗소리) | 자체 합성 | 제약 없음 | **임시** |
| `assets/audio/music/lp_01.wav` ~ `lp_06.wav` | 나만의 방 LP 6곡(곡명·아티스트는 예시) | 자체 합성 | 제약 없음 | **임시** |
| `assets/audio/music/nature_bird.wav`, `nature_wind.wav`, `nature_stream.wav` | 나만의 방 자연음 새소리·바람·계곡물(빗소리는 `rest_nature.wav` 재사용) | 자체 합성 | 제약 없음 | **임시** |
| `assets/audio/sfx/mongle_speech.wav` | 몽글 말소리 | 도메인 A 제공 | **미확인** | 최민 확인 필요 |
| `assets/poc/audio/*.wav` | PoC 시험음 | 도메인 A/초기 PoC | **미확인** | 최민 확인 필요 |

## 자체 합성 음원

위 "자체 합성" 파일은 모두 `tool/generate_scene_audio.py`가 사인파 합성과
필터링한 잡음으로 만든 것이다. 외부 샘플, 녹음, 상용 라이브러리를 쓰지 않았고
고정 시드라 다시 실행하면 같은 파일이 나온다.

```bash
python3 tool/generate_scene_audio.py
```

- 제3자 저작권·라이선스 의무가 없다. 출처 표기도 필요 없다.
- BGM 3곡과 자연음은 최종 곡이 정해지기 전의 **임시 음원**이다. 같은 파일명으로
  바꾸면 코드 수정 없이 교체된다. 교체하는 음원은 이 표에 출처와 라이선스를 추가한다.
- 음질은 사람 귀로 검증하지 않았다. 시연 전에 실제 기기에서 들어 보고 다듬는다.

## 미확인 항목 (도메인 A)

`mongle_speech.wav`와 `assets/poc/audio/`의 생성 방식과 사용 권리는 이 문서 작성자가
확인하지 못했다. 최민이 출처와 라이선스를 이 표에 채운다. 확인 전에는 외부 공개 배포에
쓰지 않는다.

## 최종 검수 기록 (도메인 B, 2026-12-08)

`assets/audio/music/` 13개 WAV를 Python 표준 라이브러리로 측정했다(22.05 kHz, 모노, 16비트).

- 최대 피크는 -10.5 ~ -9.1 dBFS로 모두 클리핑 여유가 있다.
- 평균 음량(RMS)은 -25.6 ~ -21.6 dBFS 범위다. 바람(`nature_wind.wav`)이 가장 작고 나머지는 약 4 dB 안에 모여 있다. 새소리 음량 보정 이후 극단적으로 큰 파일은 없다.
- 반복 이음매(처음·끝 샘플 차이)는 최대 0.015(`rest_nature.wav`)로, 반복 때 딱 소리가 날 만큼 큰 불연속은 없다.

한계: 위 수치는 기계 측정이다. **음질과 듣기 편안함은 사람 귀로 검증하지 않았다.** 실기기에서 들어 보는 확인과 `mongle_speech.wav`·`assets/poc/audio/`·배경 이미지(`my_room_valley/mountain.png` 등)의 사용 권리 증빙은 여전히 **대기**다. 이번 검수는 권리를 확인했다고 주장하지 않는다.
