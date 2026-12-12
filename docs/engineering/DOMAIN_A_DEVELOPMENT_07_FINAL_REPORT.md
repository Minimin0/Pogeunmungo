# Domain A Development 07 Finalization — 원본 애니메이션·LP 통합

## 판정

**구현 완료, 출시 승인 대기.** [07 보고서](DOMAIN_A_DEVELOPMENT_07_REPORT.md) 작성 당시 찾지 못한 Team Handoff V2 원본 ZIP이 2026-12-04 Downloads에 추가되어, 기존 PR #30에서 몽글 원본 프레임과 LP 독립 레이어를 연결했다. 원본 이미지의 픽셀과 기존 UI/보안 경로를 변경하지 않았다. 승인된 음악·자연음은 여전히 없으므로 실제 재생 및 LP 회전은 해당 소스가 연결될 때에만 동작한다. 운영 개인정보 저장은 계속 OFF이다.

## 원본·출처 검증

- 입력: `/Users/choimin/Downloads/Pogeunmungo_Team_Handoff_V2.zip`. `unzip -t` PASS, ZIP 항목 568개. 압축 해제본의 `SHA256SUMS.txt`에 등재된 567개 파일 모두 SHA-256 PASS(나머지 1개는 체크섬 파일 자체). 원본 ZIP과 내용은 변경하지 않았다.
- 확인 문서: `START_HERE.md`, `PACKAGE_QA.md`, `SHA256SUMS.txt`, `Integration/DEVELOPMENT_HANDOFF.md`, `Integration/LAYER_LAYOUT_V2.json`, `Pogeunmungo_Phase03_Pilot/DESIGN_SYSTEM.md`, `Pogeunmungo_Phase03_Pilot/LAYER_LAYOUT.json`, `Flow_Reference_V3/SCREEN_REGISTRY.csv`. `Review_Hold`는 사용하지 않았다.
- 몽글 원본 24 PNG 전부 `Pogeunmungo_Assets/characters/animation/FRAME_MANIFEST.csv`의 SHA-256과 일치. 구성은 blink/happy/neutral/sad/surprise/think 각 1장, greet/idle/nod 각 4장, talk 6장이다. 모두 768×1024, pivot `(384,972)`. 사용 중인 22프레임의 앱 복사본이 원본과 바이트 단위로 같다. 연결되지 않은 blink/surprise 각 1장은 번들 미등록.
- LP 원본 7 PNG 전부 `Pogeunmungo_Assets/ASSET_MANIFEST.csv`의 SHA-256과 일치. 현재 쓰는 디스크·라벨 01 두 장만 원본과 바이트 단위로 복사했다. 라벨 02~06은 소스 음악이 없어 미등록. 해상도는 각각 360×360, 120×120. 상세 경로와 권리 상태는 [에셋 계약](ASSETS.md)에 기록했다.

## 실제 구현

| 영역 | 연결 결과 | 검증 한계 |
| --- | --- | --- |
| 서점 몽글 | B01의 기존 좌표 `Rect.fromLTWH(138.7,280,112.59,154)`에 원본 idle 4프레임/360ms. 앱 비활성·대화/휴식 화면·화면 종료 시 타이머 정지. Reduce Motion은 첫 프레임 고정. | 공간 전면의 새 미술 요소는 없음. 실제 iPhone FPS·메모리 측정 대기. |
| 사서 몽글 | C01 기존 대화 영역에 인사 4/220ms, 끄덕임 4/220ms, 대화 6/150ms, 대기 4/360ms와 행복·생각·슬픔·중립 표정을 대화 상태에 연결. 발화 텍스트 표시 중 대화 프레임, 안전 안내 중 슬픈 정적 프레임. 상태 종료·이탈 시 타이머 해제. 이미지 로딩 실패 시 기존 정적 에셋으로 대체. | 프레임의 정적 크기·pivot·대표 프레임 외곽은 확인했지만 시뮬레이터 동영상/실기기 연속 재생의 시각 품질은 대기. |
| LP | 원본 디스크와 라벨 01을 Flutter의 두 독립 이미지 레이어로 표시. 실제 `AudioPhase.playing`이고 음악 소스가 있을 때만 6초/회 회전. 일시정지·정지·Reduce Motion 때 회전하지 않고 화면 종료 시 ticker 해제. | 권리 확인된 음악·자연음 소스가 없어 현재 앱에서 재생 버튼 비활성. 실제 회전 청취·기기 동작은 미검증. |
| 효과음·보안 | 기존 자체 합성 WAV 6개, SfxPlayer, 다중 기기 동의 Realtime 및 서버 RPC 동의 행 잠금 유지. DB·RLS·Auth·Keychain·Domain B 파일 변경 없음. | 실제 음질 청취, 운영 로그, 실기기 Keychain 검증은 기존 출시 차단 항목. |

대표 프레임을 시각적으로 확인했고 idle/greet/nod의 콘텐츠 경계 이동은 원본 좌표에서 최대 수 픽셀 수준이었다. 후보 프레임을 제품용 애니메이션 최종 승인으로 해석하지 않는다. 위젯 테스트는 프레임 전환·정지와 LP의 재생 상태 동기화를 검증한다.

## 변경 범위와 협업

변경: `lib/app/guest_journey_page.dart`, `lib/features/librarian/presentation/{librarian_page,mongle_animation}.dart`, `lib/features/rest/presentation/rest_page.dart`, `pubspec.yaml`, 사용 PNG 22+2, 기존 여정/사서/휴식 테스트 및 새 몽글·LP 테스트, [ASSETS.md](ASSETS.md), 이 보고서. 신규 패키지·에셋 생성·제품 DB 마이그레이션·기존 디자인 수정 없음. 다른 작업 트리와 팀원 브랜치 변경 없음.

브랜치 `feature/domain-a-emotional-experience`, 기존 [Draft PR #30](https://github.com/Minimin0/Pogeunmungo/pull/30) 사용. PR base는 `feature/domain-a-product-data-integration`이며 선행 PR #28 → #29 → #30 의존성을 유지한다. 구현 커밋 `05d91f286f9d3b33750bb5afc0f914c8184cc536`. 이 보고서의 커밋은 PR HEAD에서 확인한다. 원격 병합 없음.

## 검증 결과

| 검사 | 결과 | 근거 |
| --- | --- | --- |
| 원본 ZIP 압축·SHA 및 런타임 PNG 동일성 | PASS, 568개 항목·567개 checksum·24개 사용 PNG 일치 | `/private/tmp/pogeunmungo_v2_checksum.log`, `cmp` |
| Dart format / Flutter analyze | PASS, 분석 0건 | `/private/tmp/pogeunmungo_a07final_format.log`, `pogeunmungo_a07final_analyze.log` |
| 전체 Flutter test | **714 PASS / 3 SKIP** | `/private/tmp/pogeunmungo_a07final_full_test.log`; 기존 711 PASS / 3 SKIP 유지, 새 테스트 3개. |
| 몽글·LP 및 게스트 여정 위젯 테스트 | PASS | `/private/tmp/pogeunmungo_a07final_focused.log` 및 전체 테스트 |
| 로컬 Auth/Data/Realtime 통합 | 최종 **2 PASS**. 최초 1 PASS / 1 FAIL(스택 기동 직후 Realtime 이벤트 대기 초과), 단독 재시도 1 PASS, 두 테스트 연속 재실행 2 PASS. 초기 불안정은 남은 위험. | `/private/tmp/pogeunmungo_a07final_local_tests.log`, `pogeunmungo_a07final_realtime_retry.log`, `pogeunmungo_a07final_local_tests_warm.log` |
| pgTAP | **35 PASS** | `/private/tmp/pogeunmungo_a07final_pgtap.log` |
| 직접 API 보안 테스트 | **71 PASS** | `/private/tmp/pogeunmungo_a07final_api.log` |
| iOS Simulator Debug Build·설치·기본 입장 화면 | PASS, iPhone 17 Pro 시뮬레이터에서 실행 및 입장 화면 캡처 확인 | `/private/tmp/pogeunmungo_a07final_ios_build.log`, `/private/tmp/pogeunmungo_a07final_sim_entrance.png` |
| 실제 시뮬레이터 애니메이션 캡처·효과음 주관 청취·iPhone 실기기 | **NOT RUN** | 영상/음향·실기기 별도 확인 필요 |
| `git diff --check` 및 민감정보·변경 범위 | PASS, 의심 비밀 패턴 0건 | 최종 Git 검토 |

## 남은 차단 요소

1. 음악·자연음 권리 증빙과 실제 LP 트랙 연결 전 음악 재생 및 LP 회전을 제품 기능 완료로 표시하지 않는다. 현재 SFX 6개의 배포 승인과 실제 청취도 대기한다.
2. 몽글 프레임의 연속 재생 시 떨림·알파 경계와 iPhone 메모리·FPS·접근성은 실기기에서 확인한다. 현재 정적 fallback을 유지한다. 로컬 Realtime 테스트는 콜드 스타트에서 이벤트 대기 초과가 한 번 발생해 기동 안정성도 다시 검증한다.
3. #28/#29/#30 리뷰 및 의존성 통합 전 제품 병합을 진행하지 않는다. 운영 개인정보 저장은 iPhone Keychain, JWT 잔여 효력, RLS/GRANT, 로그·백업·동의 경합의 출시 게이트를 모두 통과할 때까지 OFF로 유지한다.
