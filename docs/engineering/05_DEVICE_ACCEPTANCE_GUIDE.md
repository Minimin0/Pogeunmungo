# 05 — 시뮬레이터·실기기 사용자 검수

이 가이드는 로컬 통합 후보 `integration/domain-a-design-readiness`의 실제 앱을 검수한다. 사용자 개인정보와 운영 Supabase는 사용하지 않는다. A02/C01/F01 승인 원본은 검수 ZIP의 `references/`에 있으며 원본을 수정하지 않는다.

## 자동 시뮬레이터 검증

```sh
cd /private/tmp/pogeunmungo-domain-a-design-readiness
flutter devices
xcrun simctl boot A97DF507-2F9A-41DC-998D-09D336754613
flutter pub get --offline
flutter test --no-uninstall -d A97DF507-2F9A-41DC-998D-09D336754613 integration_test/guest_product_journey_test.dart --reporter expanded
```

이미 부팅된 시뮬레이터에는 `simctl boot`을 다시 실행할 필요가 없다. 이 테스트는 실제 `lib/main.dart`에서 시작하여 게스트 입장, 공간 이동, 몽글 대화, 추천 수락, 휴식 타이머 시작·취소, 서점 복귀를 조작한다. 네 장의 화면 캡처는 앱의 임시 폴더에 기록된다. 테스트 후 `xcrun simctl get_app_container booted dev.example.pogeunmungo data`가 반환하는 경로의 `tmp/pogeunmungo_05_*.png`에서 확인한다. 결과가 1 PASS여도 로그인·기록·열람 책상 진입까지 통과했다는 뜻은 아니다.

## 제품 앱 직접 조작

```sh
cd /private/tmp/pogeunmungo-domain-a-design-readiness
flutter run -d A97DF507-2F9A-41DC-998D-09D336754613 --debug
```

1. A02에서 게스트 입장 후 서점에 도달한다. 몽글 카운터까지 이동하여 **명시적으로** 대화를 시작한다.
2. C01에서 목적 선택, 감정, 휴식 목적을 고른다. 안전 안내·대화 종료·재진입을 별도로 확인한다.
3. 추천에서 한 권, 실제 추천 이유, 수락, 다른 책 보기, 책 카드와 뒤로 가기를 확인한다. 거절·재추천이 서버 기록으로 남는지는 #37 병합 전까지 검증 완료 처리하지 않는다.
4. 서점 공간, 책장, 열람 책상에서 휴식 진입을 각각 확인한다. 현재 열람 책상의 `AppRoutes.rest`는 placeholder이므로 실패가 예상되며 발견 결과를 기록한다.
5. F01에서 15/30/60분 선택, 시작·일시정지·재개·취소, 화면 이탈·재진입을 확인한다. 음악은 명시적 재생 전 자동 재생되지 않아야 한다.
6. 합성 로컬 계정으로 로그인, 기록 조회, 로그아웃, 계정 전환, 앱 재시작을 확인한다. 실제 개인정보를 입력하지 않는다.
7. A02·C01·F01을 승인 원본과 같은 상태에서 나란히 비교한다. 특히 Safe Area, 텍스트 크기, 버튼 위치와 스크롤을 작은 iPhone에서도 확인한다.

## 실기기

```sh
xcrun devicectl list devices
flutter devices
flutter run -d <실제_기기_ID> --debug
```

기기 서명 및 설치가 가능하면 합성 계정으로 Keychain 세션 저장·앱 강제 종료 후 복원·갱신·로그아웃·계정 전환을 확인한다. 기존 access JWT로 민감 데이터가 계속 읽히는지 로컬 테스트 서버에서 별도로 검증한다. 오디오 실청취, 무음 모드, 인터럽트, 백그라운드 전환, 발열·프레임 지연, 터치 영역도 기록한다. 연결된 실기기가 없으면 모두 **NOT_RUN**으로 남긴다.

운영 서버는 연결하지 않는다. 로컬 인증이 필요한 경우에만 저장소 밖의 임시 `dart-define` JSON 파일에 프로젝트 전용 로컬 URL과 **publishable** 키를 넣어 `--dart-define-from-file=<절대경로>`로 실행한다. `service_role` 키는 앱에 넣지 않는다.
