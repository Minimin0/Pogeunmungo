# Domain A Development 07 — Audio, Librarian Animation & Emotional Experience

## 판정과 기준

**조건부 구현 완료, 제품 출시 불가.** 기존 게스트 여정에 자체 합성 효과음과 몽글 표정 전환을 연결하고, 독립 로컬 Supabase에서 두 세션의 대화 저장 동의 동기화와 저장 경합을 검증했다. 승인된 제품 음악·자연음 및 LP 레이어가 없어 해당 재생과 회전 애니메이션은 활성화하지 않았다. 실제 청취·실기기 성능·전체 84개 화면 대조도 완료하지 않았다.

- 기준 `origin/develop`: `0519f6ad6404c38fd2887e0a7126abc9dc83dd76`. [Draft PR #28](https://github.com/Minimin0/Pogeunmungo/pull/28) `f126df12471deb60e91720f47ad5161bfb497666`, [Draft PR #29](https://github.com/Minimin0/Pogeunmungo/pull/29) `bf258aa5aeacbcc8e4350ea3300f257217cf7926`; 둘 다 OPEN이며 #29는 #28 기반이다. 본 브랜치 `feature/domain-a-emotional-experience`는 #29 커밋에서 분기했다. 구현 커밋 `05df0d452dc5854c9c7bb3ce16a57327ee21c5ba`. #28 → #29 → 본 PR 순서로 리뷰·통합해야 한다. 원격 병합 없음.
- worktree: `/private/tmp/pogeunmungo-domain-a-07`. 기존 Desktop의 미커밋 아트와 타 브랜치는 변경하지 않았다.
- 검토용 [Draft PR #30](https://github.com/Minimin0/Pogeunmungo/pull/30): OPEN, base `feature/domain-a-product-data-integration`, 병합 없음.
- 기준: [제품 명세](../PRODUCT_SPEC_V2.md), [도메인](DOMAIN_CONTRACTS.md), [DB](DATABASE_CONTRACT.md), [보안](SECURITY_CONTRACT.md), [팀 가이드](TEAM_DEVELOPMENT_GUIDE.md), [05](DOMAIN_A_DEVELOPMENT_05_REPORT.md), [06](DOMAIN_A_DEVELOPMENT_06_REPORT.md), [에셋 계약](ASSETS.md). `Pogeunmungo_Team_Handoff_V2.zip`, `DESIGN_SYSTEM.md`, `LAYER_LAYOUT.json`, 84개 상태 명세 원본은 Desktop·Downloads 및 저장소에서 찾지 못했다. 해당 원본과의 최신 대조는 **NOT RUN**. 저장소의 기존 몽글 프레임·UI 토큰만 확인했다.

## 구현과 화면 연결

| 영역 | 실제 결과 | 제한 |
| --- | --- | --- |
| 몽글 | 대화 화면의 기존 중립 프레임과 안전 안내의 기존 슬픈 프레임을 전환하고 사전 로딩한다. Reduce Motion에서는 전환 시간을 0으로 한다. 종료·재진입 때 기본 표정으로 돌아간다. | 프레임은 각 표정 1장뿐이다. 대기·인사·고개 끄덕임·방향 애니메이션은 제작/검증된 프레임이 없어 정적 fallback. 새 이미지 제작 없음. |
| 발화음 | 텍스트 애니메이션의 기존 3글자 간격 콜백을 `voice` 채널의 자체 합성 WAV에 연결했다. 기존 `AudioController`의 중복 재생 차단, 음량·음소거·발화음 스위치, 건너뛰기·안전 안내·화면 종료 정지를 재사용한다. | 실제 청취 품질 및 iOS 무음 모드 검수 대기. |
| 효과음 | `AudioSfxPlayer`를 앱 루트 `SfxScope`에 주입했다. 입장/퇴장, 추천 카드 등장·재추천 페이지 전환, LP 시작 ID를 연결했다. 플레이어는 재생할 때만 초기화한다. Domain B 발걸음은 구현하지 않았다. | LP 음악 소스가 없어 LP 시작음은 현재 화면에서 재생되지 않는다. |
| 휴식 | 기존 음악·자연음 독립 음량, 재생/일시정지/정지, 절대 시각 타이머, 오류 UI 유지. 비활성화·일시중단 시 재생을 멈추고 복귀 시 타이머를 재확인하며 자동 재개하지 않는다. 화면 종료 시 두 휴식 채널 정지. | 권리/청취 확인된 음악·자연음과 승인 LP 레이어가 없어 재생 버튼은 비활성이다. LP 회전·실제 믹싱·AVAudioSession 실기기 조정은 미완료. |
| 기존 기능 | 인증/Keychain 및 Domain A 06의 loopback 전용 Repository 주입을 유지했다. 운영 개인정보 저장 OFF, 서버 추천 이력·계정 삭제 차단, Domain B 코드·DB 미변경. | 제품 데이터 PR #28/#29 병합 전이다. |

몽글 중립·슬픔 PNG는 각각 768×1024이며 알파 마스크가 픽셀 단위로 동일하고 콘텐츠 경계가 `(55,72)~(712,971)`이다. 두 원본을 수정하지 않았다. 시뮬레이터 기본 입장 화면 캡처: `/private/tmp/pogeunmungo_a07_simulator_entrance.png`. 몽글 실제 애니메이션 캡처, FPS·메모리 수치, 시뮬레이터 청취는 **NOT RUN**.

## 음원 출처·권리

`tool/generate_product_sfx.py`가 Python 표준 라이브러리로 새로 합성한 16비트 mono 22.05 kHz PCM 파일 6개다. 외부 게임 음원·샘플·녹음·생성형 이미지와 무관하다. 제작/관리: 최민 Domain A 개발. 내부 개발·시뮬레이터 검증용 후보이며 최종 청취/배포 승인은 대기 중이다. 자세한 사용 경계는 [ASSETS.md](ASSETS.md)에 기록했다. 기존 `assets/poc/audio/` 네 WAV는 건드리지 않았고 새 제품 흐름에서 참조하지 않는다. 기존 pubspec의 POC 디렉터리 등록은 여전히 남아 있으므로 출시 빌드에서는 제외 검증이 필요하다.

| 파일 | SHA-256 |
| --- | --- |
| `card_appear.wav` | `838b1aca2a49ccc57f8515e44af653d6263f48c486a254aeefc064a59b0805d4` |
| `door_bell.wav` | `92666d204917e70ae8418e75d1e9ea42aeb4a2589be1d75bfb7603105b19846c` |
| `door_close.wav` | `c324e703ce76a0c886590c24eb3fd57a7c7255c75abe5f8a803e0d2d7187dd7a` |
| `lp_start.wav` | `548f95e2079f500d8556c0928b431f0af7b27e36bbceb070c19490a33e0000ca` |
| `mongle_speech.wav` | `621dc95c87a54003c949c81cac24deaa03152c08d0da2da91f0235032bc2e9a8` |
| `page_turn.wav` | `9cdba4fb57c8f2cfc0c7be0ef3fa5097de918fa1761980b0360f5cb5f892e946` |

## 다중 기기 동의 동기화와 원문 보호

새 마이그레이션 `20261203144230_realtime_preference_consent.sql`은 RLS가 적용된 `user_preferences` **하나만** `supabase_realtime` publication에 넣는다. 대화 본문 테이블은 publication에 넣지 않았다. Flutter Repository는 사용자 ID 필터의 UPDATE를 구독하고 구독 완료 시 서버 값을 재조회한다. 철회 이벤트·연결 오류·인증 변경·재확인 실패 시 로컬 저장 게이트를 닫는다. 대기 중 저장은 epoch 검사로 RPC 전 중단한다. 실제 원문 RPC 직전에는 기존처럼 서버 동의를 다시 조회하며 서버의 `save_conversation` RPC는 동의 행 잠금 및 재검증을 유지한다. 화면의 저장 버튼도 철회 스트림에 따라 숨긴다.

별도 `pogeunmungo-domain-a-07` 로컬 스택(포트 55721/55722)에서 같은 합성 계정의 두 세션을 사용했다. 한 세션의 철회가 다른 세션에 도달하는 것, 철회 후 원문 저장 거부·DB 행 미증가, 동시 저장/철회 결과와 실제 행 수 일치, Realtime 연결 해제 후 저장 차단을 확인했다. 기존 A/B 사용자 격리 회귀도 별도 실행했다. `kong`, `rest`, `auth`, `realtime`, `db` 컨테이너 및 Flutter/API 테스트 로그에서 세 합성 원문 sentinel 문자열 출현 **0건**을 확인했다. 운영 로그 수집기/프록시, 실제 기기 디버그 로그는 **NOT RUN**. 이미 서버로 전송된 RPC 본문은 앱이 완전히 회수할 수 없다. 철회와 RPC 전송 사이의 짧은 네트워크 경합은 출시 위험이며, 서버 행 잠금은 **저장 결과**를 통제한다.

검증 후 해당 격리 스택의 합성 테스트 계정 18개만 삭제하고 스택을 볼륨 백업과 함께 중지했다. 다른 프로젝트의 컨테이너·볼륨은 변경하지 않았다.

## 검증 결과

| 검사 | 결과 | 근거 |
| --- | --- | --- |
| `dart format`, `flutter analyze --no-pub`, `git diff --check` | PASS, 분석 0건 | `/private/tmp/pogeunmungo_a07_format.log`, `pogeunmungo_a07_analyze.log` |
| 전체 `flutter test --no-pub --reporter expanded` | **711 PASS / 3 SKIP** | `/private/tmp/pogeunmungo_a07_full_test.log`. 06의 708 PASS/2 SKIP 유지, 신규 로컬 테스트 1 SKIP |
| 별도 Flutter ↔ 실제 로컬 Auth/Data/Realtime | **2 PASS** | `/private/tmp/pogeunmungo_a07_local_tests.log`. 동일 계정 두 세션 및 A/B 격리 |
| pgTAP | **35 PASS** | `/private/tmp/pogeunmungo_a07_pgtap.log`. 기존 33 + publication 비노출 2 |
| 직접 Auth/Data API | **71 PASS** | `/private/tmp/pogeunmungo_a07_api.log`. 기존 테스트를 격리 스택에 재실행 |
| DB lint / security advisor | PASS, 경고 0 | `/private/tmp/pogeunmungo_a07_lint.log`, `pogeunmungo_a07_advisor.log` |
| iOS Simulator Debug Build·설치·실행 | PASS, 기본 입장 화면 확인 | `/private/tmp/pogeunmungo_a07_ios_final.log`, 시뮬레이터 캡처 |
| 몽글 프레임/알파·WAV 형식 | PASS, 중립/슬픔 알파 마스크 동일; WAV 6개 PCM | `sips`, AppKit 픽셀 비교, `file`, SHA-256 |
| 실제 청취·iPhone 무음/인터럽트·FPS·메모리·전체 84화면 | **NOT RUN** | 실기기 및 원본 디자인 패키지 필요 |

## 변경 범위·의존성·다음 작업

변경: `lib/app/{app_services,guest_journey_page,pogeunmungo_app}.dart`, `lib/features/{audio,librarian,recommendation,rest,settings}/` 해당 파일, `assets/audio/sfx/` 여섯 WAV, `tool/generate_product_sfx.py`, `pubspec.yaml`, 새 SQL 마이그레이션·pgTAP, 관련 테스트, [ASSETS.md](ASSETS.md), 이 보고서. 새 외부 패키지·SDK 업데이트·운영 Supabase 접근 없음. 다른 프로젝트 컨테이너와 볼륨은 유지했다.

1. #28/#29가 아직 Draft이므로 본 PR도 Draft로 리뷰한다. #28 → #29 → 본 PR 순서로 통합하고 각 단계의 전체 Flutter/DB/API 회귀를 재확인한다.
2. Team Handoff V2 원본 ZIP, 최신 84화면 상태 및 승인 LP/휴식 에셋을 팀에서 제공하면 피벗·배치·프레임 품질을 대조한다. 현재는 두 정적 표정 외 애니메이션을 제품 완료로 주장할 수 없다.
3. 제품용 음악·자연음과 SFX의 청취·배포 권리 승인 후 `JustAudioPort`를 휴식 채널에도 연결하고 실제 iPhone의 무음 모드·AVAudioSession·인터럽트·재시작·성능을 측정한다. 현재 음악·자연음 자동 재생은 없다.
4. 운영 개인정보 저장 OFF를 유지한다. 실제 개인정보 서버 저장·출시는 iPhone Keychain, 전체 개인 테이블 RLS/GRANT, 로그/백업 보존·삭제 및 동의 철회 경합 정책의 팀 승인 뒤에만 검토한다.

공식 Realtime 근거: [Postgres Changes](https://supabase.com/docs/guides/realtime/postgres-changes), [Flutter subscribe](https://supabase.com/docs/reference/dart/subscribe).
