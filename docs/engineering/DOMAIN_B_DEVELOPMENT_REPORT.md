# 도메인 B 개발 완료 보고 (노대영)

작성일: 2026-12-05. 최민의 병렬 작업 분담 안내(① 공간 ② 이동·애니메이션 ③ 도서 탐색
④ BGM·효과음 ⑤ UI/UX 품질) 기준이다. 실행하지 않은 검증은 "미실행"으로 적었다.

## 1. 구현한 항목

| 영역 | 내용 | 상태 |
| --- | --- | --- |
| ① 2.5D 공간 | 캐릭터를 따라가는 카메라(서점 1.5배), 원근 크기(0.8~1.25), 바닥만 걷는 영역(`walkArea`) | 구현·시뮬레이터 확인 |
| ② 이동·애니메이션 | 8방향 이동, 방향별 걷기 프레임(#38), 바닥 터치 이동, 벽 미끄러짐, 발걸음 효과음 | 구현·시뮬레이터 확인 |
| ③ 도서 탐색 | 검수 도서 15권 유지, 검색·책장·책 카드의 로딩/빈 상태/오류+다시 시도 점검 | 기존 구현이 요구를 충족해 추가 변경 없음(테스트 존재 확인) |
| ④ 오디오 | 장면 BGM(서점·사서), 크로스페이드, 백그라운드 일시정지·재개, 효과음 추가·연결, 음원 출처 문서 | 구현. 실기기·청감 미검증 |
| ⑤ 품질 | 통합 회귀 테스트 갱신, analyze/test 통과 | 시뮬레이터까지. 실기기 미실행 |

도서 ID와 데이터 구조는 바꾸지 않았고 대체 표지 정책도 그대로다.

## 2. 변경 파일과 핵심 변경

- 오디오: `lib/features/audio/domain/scene_audio.dart`(신규), `audio_sfx_player.dart`(footstep·shelveBook),
  `app_services.dart`, `pogeunmungo_app.dart`(생명주기 attach/detach), `guest_journey_page.dart`(장면 전환),
  `book_card_screen.dart`(넘김·보관 SFX), `tool/generate_scene_audio.py`, `assets/audio/{music,sfx}/`
- 공간: `world_viewport.dart`(`following` 카메라), `space_layout.dart`(`walkArea`), `space_movement.dart`(영역 제한),
  `space_view.dart`(카메라·발걸음), `guest_journey_page.dart`(배율·영역 값)
- 문서: `AUDIO_LICENSES.md`, `AUDIO_INTERFACE_FOR_REST.md`, 이 문서
- 테스트: `scene_audio_test`, `guest_scene_wiring_test`, `book_card_sfx_test`, `space_view_camera_test`,
  `space_walk_area_test`, `world_viewport_test`(카메라), 통합 테스트 일부 갱신(접이식 메뉴)

## 3. 미완료·미확정

- BGM·자연음은 **임시 합성음**이다. 최종 곡이 정해지면 같은 파일명으로 교체한다.
- 카메라 배율·원근 배율·걷기 영역 값·발걸음 간격은 눈으로 정한 **임시 값**이다.
- 방향 프레임이 상·하·좌·우뿐이라 대각선은 가까운 방향 프레임을 쓴다.
- 휴식 화면은 최민 담당이며 오디오 인터페이스만 공유했다(`AUDIO_INTERFACE_FOR_REST.md`).
- 서버 seed 적용, recommendation_history Dart 저장소와 삭제 UI는 최민 승인·후속 작업이다.

## 4. 검증 결과

- `flutter analyze`: 이슈 없음
- `flutter test`: 803개 통과, 3개 건너뜀(통합 브랜치 기준)
- iOS 빌드: 시뮬레이터(iPhone 17 Pro) 디버그 빌드 성공
- **실기기 검증: 미실행.** 백그라운드 오디오와 AVAudioSession은 실기기에서 확인해야 한다.
- 합성 음원의 실제 청감: 미확인

## 5. 스크린샷·영상

시뮬레이터 확인은 대화 중 스크린샷으로만 했고 파일로 저장하지 않았다. 시연 영상은 미촬영이다.

## 6. 통합 시 주의

- 공통 파일 변경: `app_services.dart`, `pogeunmungo_app.dart`, `guest_journey_page.dart`, `pubspec.yaml`
- `guest_journey_page.dart`는 휴식에서 돌아올 때 화면이 완전히 사라진 뒤 서점 BGM을 재개한다
  (휴식 화면 dispose의 stop과 경합 방지). 휴식 화면을 바꿀 때 이 순서를 유지한다.
- 공간 메뉴가 접이식(#33)이라 위젯 테스트는 `space_menu_toggle`을 먼저 눌러야 한다.
- 도메인 A 음원(`mongle_speech.wav`, `assets/poc/audio`)의 출처는 확인하지 못했다(최민 확인 필요).

## 7. 음원 출처와 라이선스

`AUDIO_LICENSES.md` 참고. 새 음원은 모두 `tool/generate_scene_audio.py`로 합성한 오리지널이라
제3자 라이선스 의무가 없다.

## 7-2. 최민 6차 검수 후속 (2026-12-07)

| 항목 | 처리 | 검증 |
| --- | --- | --- |
| DB 테스트 9번 | fixture(`title like 'fixture %'`)만 세도록 격리, 정확한 제목 집합 검증 추가(plan 25→26). 공개 조건 검증은 유지 | Docker pgTAP: 도서 시드 15권 적재 상태에서 책장 26/26, 변경 전 코드는 17 vs 2로 실패 재현 |
| #37 충돌 | `DATABASE_CONTRACT.md` 충돌 해결(시드 절과 recommendation_history 절 모두 유지), 같은 테스트 수정 반영 후 푸시. MERGEABLE/CLEAN | 이력 28/28, 책장 26/26, Domain A 15/15·2/2, POC 18/18 |
| 휴식 연결 | `AppRoutes.rest`를 실제 `RestPage`로 연결(공유 `AudioController`, 15분 기본 타이머는 화면이 소유). 켜져 있던 장면 BGM은 휴식 중 끄고 화면이 사라진 뒤 복귀 | 위젯 테스트 2개 추가(공유 오디오·장면 복귀), 복귀 코드 제거 시 실패 확인 |
| A02 / D01 / F01 | 승인 시안 기준 개선(기존 에셋만 사용, 새 이미지 없음). A02: 흐린 서점+갈색 오버레이·몽글·주황/흰 버튼. D01: 상단 칩·"오늘의 책"·앞면 표시·살구색 버튼. F01: 둥근 시트·LP 카드·살구색 재생 버튼 | 시뮬레이터(iPhone 17 Pro) 캡처 `captures/domain_b_07/`. 픽셀 단위 동일 판정은 하지 않음 |

변경 사항 중 사용자 문구: A02 부제를 시안의 "마음이 쉬어가는 작은 서점 / 오늘의 마음에 어울리는 책을 만나 보세요."로, 로그인 버튼을 "로그인"으로 바꿨다. F01의 LP 선택·자연음 3종 버튼은 음원이 한 곡·한 종뿐이라 구현하지 않았다(음원 추가 후 가능). 최종 SHA는 PR 본문 기준.

## 7-3. 나만의 방·함께 듣는 방 유저플로우 반영 (2026-12-07)

기준: 사용자 유저플로우 보드 `05_나만의_방`(F01~F07, L03), `10_함께_듣는_방`(G01~G05). 이후 팀 UI는 이 구현을 기준으로 맞춘다.

| 영역 | 내용 |
| --- | --- |
| 나만의 방(F01~F07, L03) | 큰 창 배경, LP 바, 6곡 LP 목록→선택→"이 LP 틀기", 재생/일시정지, 자연음 칩 4종(새소리·바람·계곡물·빗소리, 한 번에 하나), 개별 볼륨·모두 음소거, 산/계곡 토글, 재생 실패 안내(다시 시도·다른 LP 고르기). 음악·자연음은 공유 `AudioController`의 별도 채널 |
| 함께 듣는 방(G01~G05) | 입장 시트→공동 감상(24명, 같은 곡)→참여 인원 시트("나" 표시)→양털 하트→끄덕끄덕. 닉네임만 노출, 대화·저장 없음. **P2 기능이라 로컬 가짜 데이터**(`TogetherRoomSource`)이며 서버 동기화는 없다. 신고·차단은 명세에 없어 넣지 않았다 |
| 진입 | `InteractionId.togetherRoom`(추가만, 기존 ID 불변), `AppRoutes.togetherRoom`, 서점 B10(왼쪽 아래) 접근 영역과 메뉴 "함께 듣는 방". 메뉴 "휴식" 라벨은 "나만의 방"으로 변경 |
| 범위 밖 | 수면 타이머·백그라운드 재생(P1), F04의 진행 막대·시간(재생 위치 API 없음), 서버 연동 |
| 기존 코드 | `RestPage`·`RestTimer`(최민)는 삭제하지 않고 남겼다. 라우트·서점에서는 더 이상 쓰지 않는다. 타이머는 P1이라 유저플로우 구현에서 제외 |

검증: `dart format` 변경 없음, `flutter analyze` 이슈 0, `flutter test` 820 통과·3 건너뜀. 새 테스트: 나만의 방 7개, 함께 듣는 방 6개, 서점 B10 진입·복귀 1개, 라우트·InteractionId 갱신. iPhone 17 Pro 시뮬레이터에서 F01~F07, G01~G05 캡처(`captures/domain_b_08/`; F05~F07은 최신 빌드 기준, G04·G05는 군중 배치 변경 전 캡처라 갱신 필요). **미검증**: L03의 시뮬레이터 화면(위젯 테스트로만 확인), 합성 음원의 실제 청취 품질, 실기기·백그라운드 오디오(AVAudioSession).

후속 수정: 군중은 모두 창을 향한 뒷모습(`*_up.png`)이고, 양털 하트는 누를 때마다 **내 캐릭터** 머리 위에서 하나씩 떠올라 사라지며(최근 5개), 끄덕끄덕은 캐릭터 몸은 움직이지 않고 **내 캐릭터** 머리 양옆의 `( )` 표시가 깜빡인다(모션 줄이기에서는 고정). 군중은 서로 겹치지 않는 3×5 격자이고 하트 문구는 "양털 하트 N개를 눌렀어요"(내가 누른 횟수)다. 시뮬레이터에서는 뒷모습 군중만 확인했고 하트·끄덕임 움직임은 위젯 테스트(위치·이동량)로만 검증했다.

남은 리스크: 새 배경·방문객은 사용 권리 증빙 대기, 곡명·아티스트는 예시.

## 8. PR

| PR | 내용 |
| --- | --- |
| [#43](https://github.com/Minimin0/Pogeunmungo/pull/43) | 장면 BGM·효과음 기반 (최종 커밋 `4f67436`) |
| [#44](https://github.com/Minimin0/Pogeunmungo/pull/44) | 따라가는 카메라·원근·발걸음·걷기 영역, #38 포함 (최종 커밋 `e1d5433`) |
| [#45](https://github.com/Minimin0/Pogeunmungo/pull/45) | 위 두 PR과 팀원 PR #33/#39/#40/#42를 합친 통합 PR (통합 커밋 `16d23ff` 이후 이 보고서 추가) |

#45를 병합하면 #33, #38, #39, #40, #42, #43, #44는 닫아도 된다.
