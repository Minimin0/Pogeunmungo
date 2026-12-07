# 팀 정렬 가이드: 나만의 방·함께 듣는 방

작성: 2026-12-07 (노대영, 도메인 B) · 대상: 최민(도메인 A)

기준은 유저플로우 보드 `05_나만의_방`, `10_함께_듣는_방`이다(로컬 `design-local/flow/boards/`). 도메인 A의 휴식/오디오 UI는 아래 구현에 맞춘다.

## 맞춰 주세요

1. **휴식 화면은 `MyRoomPage`**(`lib/features/rest/presentation/my_room_page.dart`)를 쓴다. 기존 `RestPage`·`RestTimer`는 라우트에서 빠졌다(코드는 남김). 타이머·수면 모드는 P1이라 이번 플로우에 없다.
2. **오디오 계약 유지**: 화면은 공유 `AudioController`만 쓴다. 음악=`music`, 자연음=`nature` 채널. 화면이 닫히면 `stopRest()`. 앱이 `pauseForInterruption`을 부른다.
3. **LP·자연음 카탈로그**는 `lib/features/rest/domain/lp_catalog.dart`가 단일 출처다. 음원을 바꿀 때는 같은 파일명으로 교체하거나 이 파일만 고친다.
4. **함께 듣는 방**은 `lib/features/together/`. 서버 연동이 필요해지면 `TogetherRoomSource`(참여자·하트 수·끄덕임 수·곡)를 구현해 `TogetherViewModel`에 주입하면 화면은 그대로다. 지금은 `LocalTogetherRoomSource`(가짜 데이터).
5. **공통 계약 추가**(기존 값은 바꾸지 않음): `InteractionId.togetherRoom('togetherRoom')`, `AppRoutes.togetherRoom = '/together-room'`.
6. 서점 메뉴 라벨 "휴식"은 "나만의 방"으로 바뀌었다.

## 합의가 필요한 것

- 새 배경 2장·방문객 5장(`ASSETS.md` 참고)은 사용자 제작 로컬 에셋이다. 사용 권리·디자인 승인 확인 필요.
- 함께 듣는 방은 명세상 P2다. 이번 PR은 시연용 가짜 데이터이며, 실제 동기화·신고·차단 정책은 정해지지 않았다.
- 곡명·아티스트는 예시다. 음원은 자체 합성 임시 음원이다.

## 검증 상태

자동 테스트와 시뮬레이터 캡처는 `DOMAIN_B_DEVELOPMENT_REPORT.md` 7-3 참고. 실기기 오디오와 합성 음원의 청취 품질은 미검증이다.
