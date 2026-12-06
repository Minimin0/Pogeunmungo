# Domain A Development 02 — 차단 요소 해소와 실행 검증

작성: 2026-12-05 · 브랜치: `feature/librarian-user-data-completion` · 기준 `origin/develop` `39af8e846e2add1e8f6ecc13bf1323147be0f39a` · [Draft PR #42](https://github.com/Minimin0/Pogeunmungo/pull/42)

## 1. Executive Summary

**판정: PARTIAL.** 기존 [Domain A 완료도 보고서](PARALLEL_DOMAIN_COMPLETION_REPORT.md)의 로컬 Flutter–Supabase Skip 3건을 실제 실행해 각각 PASS를 확보했다. F01 개인 휴식 공간과 C01 카운터 레이어를 승인 에셋으로 보완했고, iPhone 14 Pro Simulator에서 두 화면을 독립 실행해 캡처했다. PR #37의 이력 스키마를 별도 로컬 스택에 적용해 pgTAP 88 PASS와 사용자 A/B 실제 API assertion 14 PASS를 추가 확인했다. **#37은 여전히 미병합·충돌 상태이며, 추천 이력 서버 Repository는 BLOCKED**다. 실제 개인정보 운영 저장과 출시는 승인 불가다.

## 2. 이전 작업 대비 개선

| 항목 | 이전 | 이번 |
| --- | --- | --- |
| 전체 Flutter 회귀 | 734 PASS / 3 SKIP | **735 PASS / 3 SKIP**, 신규 F01 작은 화면 테스트 1건 추가 |
| Skip 3건 | 환경 변수 없이 미실행 | **3 PASS**, 각 실제 로컬 Auth/Repository/Realtime 테스트로 실행 |
| C01 | 캐릭터 앞에 카운터 없음 | 기존 독립 `counter_labeled.png`를 원본 좌표 비율에 맞춰 전경 레이어로 배치 |
| F01 | 방 배경을 75% 흰색으로 가려 공간감 상실 | 원본 배경을 그대로 보이고 하단 조작 패널을 F01 화면 비율에 맞춤 |
| #37 | 미병합 의존성 | 실제 충돌 파일 특정, 격리 DB에서 마이그레이션·RLS 검증 완료. 병합 대기는 유지 |
| 도서 | 단일 서점 자료 중심 | 15권 ISBN 체크섬 재검증, 제2 자료 대조; 1권의 전자책 ISBN 오류 발견 |

## 3. 통합 상태와 PR #37

`git fetch origin --prune` 후 `origin/develop`은 위 SHA 그대로였고 #42는 Draft/OPEN/MERGEABLE이었다. #37은 OPEN/CONFLICTING (`52192ae3018fb9282a5e21050536c7afbbb9219a`)이며, `git merge-tree --write-tree origin/develop origin/feature/domain-b-recommendation-history`의 유일한 내용 충돌은 `docs/engineering/DATABASE_CONTRACT.md`다. develop의 최신 검수 도서·시드 설명을 유지하면서 #37의 새 이력 테이블 설명을 추가해야 한다. #37의 `domain_a_product_security_test.sql`은 “이력 테이블 없음” 단언을 “RLS 적용된 이력 테이블 존재”로 바꿔야 한다. **팀원 원본 브랜치와 계약 문서를 이번 PR에서 수정하거나 원격 병합하지 않았다.** #32·#38은 충돌, #33·#39·#40은 병합 가능 상태였다(조회 시점 기준).

#37의 SQL을 **격리된 QA 복사본**에만 적용했다. `20261205110000_domain_b_recommendation_history.sql` 적용 성공, 5개 pgTAP 파일 **88/88 PASS**. 검수 도서 시드를 QA DB에만 넣고 합성 A/B 계정의 직접 Auth/Data API로 **14/14 PASS**: anon SELECT 차단, A 제안 저장, B의 A 기록 읽기·응답 차단, 단회 응답, 중복 request ID 차단, 오래된 catalogVersion 차단, user_id 위조 차단, 로그아웃된 JWT의 기록 읽기 차단을 반환 데이터와 실제 행으로 확인했다. 관리자 호출은 일반 사용자 RLS의 성공 증거로 쓰지 않았다. 이 테스트는 #37 병합 검토의 근거이며 제품 서버 저장 활성화 근거가 아니다.

## 4. 추천 이력 서버 연동

**BLOCKED.** develop에는 `recommendation_history` 제품 테이블이 없고 #37은 미병합이다. 이번 PR에서 중복 migration/RPC/Dart 서버 Repository를 만들지 않았다. 기존 `MemoryRecommendationHistory`는 게스트·테스트에 계속 사용한다. 병합 뒤 Domain A가 `SupabaseRecommendationHistoryRepository`를 구현할 때 `(user_id, request_id)` 재시도를 기존 행의 `book_id`·`catalog_version`과 대조하고, 단회 응답 및 사용자 전환 시 늦은 결과 차단을 검증해야 한다. 감정 원문과 추천 이유 원문은 서버 이력에 넣지 않는다.

## 5. 기존 Skip 3건의 실제 실행

| Flutter 테스트 | 환경 | 결과 |
| --- | --- | --- |
| `supabase_auth_repository_local_test.dart` | 기존 포근문고 로컬 POC `127.0.0.1:55321` (테스트의 고정 포트 계약) | **1 PASS**: 합성 사용자 가입·복원·로그아웃·재로그인 |
| `supabase_private_data_local_test.dart` | 별도 QA 스택 `127.0.0.1:55921` | **1 PASS**: 설정/대화 저장·조회, A/B 격리 및 실패 경로 |
| `consent_realtime_local_test.dart` | 같은 QA 스택, Realtime 기동 | **1 PASS**: 두 세션의 동의 철회·저장 경합 |

`LOCAL_SUPABASE_URL`과 `LOCAL_SUPABASE_KEY`를 테스트 실행 프로세스에만 `--dart-define`으로 전달했다. 실제 값은 보고서·Git·공유 로그에 남기지 않았다. 세 테스트는 포트 요구가 달라 개별 명령으로 실행했으며, 전체 테스트의 Skip 3건을 PASS로 바꿔 표기하지 않는다. 운영 서버 및 실제 개인정보는 사용하지 않았다.

## 6. 나만의 방과 휴식 구현

[제품 명세](../PRODUCT_SPEC_V2.md)의 F07과 [전환 명세](../design/SCREEN_TRANSITIONS.md)의 F01은 **같은 개인 휴식 공간**이다. 대화·추천 없이도 접근할 수 있는 기존 `_openRest` 경로와 화면 복귀, `AudioController`, `RestTimer`, `SfxScope`를 보존했다. [RestPage](../../lib/features/rest/presentation/rest_page.dart)의 기존 승인 `rest_room.png`를 덮는 과도한 흰색 오버레이를 제거하고 Safe Area 안의 ‘나만의 방’ 헤더·뒤로 가기·스크롤 패널을 배치했다. 화면 높이 43% 패널은 1170×2532 F01 원본에서 방이 보이는 비율에 가깝다. 음원 소스가 없을 때 “아직 선택한 LP가 없어요”/“사용 가능한 자연음이 아직 없어요”를 표시하고 재생 버튼은 비활성화한다. 자동 재생은 없다. 작은 390×667 화면에서 배경·헤더·무음 상태와 오류 없음 테스트를 추가했다.

기존 타이머는 앱 경로에서 **10분 임시 값**을 주입하고 있다. 명세의 15/30/60분 선택은 P1이고, 이번에 이를 완료로 주장하지 않는다. 권리 확인된 음악·자연음 선택 목록과 팀원 오디오 엔진이 준비되기 전 LP/자연음 재생은 BLOCKED다. 새로운 음원, 오디오 설정, BGM/SFX 엔진은 구현하지 않았다.

## 7. 변경 파일과 소유권

- `lib/features/librarian/presentation/librarian_page.dart`: 기존 승인 카운터 에셋의 전경 배치.
- `lib/features/rest/presentation/rest_page.dart`: F01 배경 가시성·헤더·패널·무음 빈 상태.
- `test/features/librarian/librarian_page_test.dart`: C01 배경/캐릭터/카운터 레이어 및 작은 화면 유지.
- `test/features/rest/rest_page_test.dart`: 작은 iPhone 레이아웃·무음 시작, 스크롤 후 자연음 제어 검증.
- 이 보고서, [실기기 가이드](02_DOMAIN_A_DEVICE_VERIFICATION_GUIDE.md), 두 시뮬레이터 캡처.

기존 팀원의 서점 공간·이동·카탈로그·BGM·SFX·오디오 엔진 파일과 승인 에셋 원본, `pubspec.yaml`, DB migration은 이번 브랜치에서 변경하지 않았다. 카운터·방 배경은 이미 앱 번들에 등록된 원본이다. 임시 시뮬레이터 실행 대상은 제거했고 PR에 포함되지 않는다.

## 8. 화면별 실제 캡처와 디자인 비교

| 화면 | 실제 증거 | 디자인 비교/한계 |
| --- | --- | --- |
| A02 | [이번 기본 제품 앱 시뮬레이터 캡처](captures/domain_a_02/A02_simulator_current.png) | 기본 앱을 다시 설치·기동해 입장 화면 확인. C01/F01 캡처용 독립 실행 대상과 구분. |
| C01 | [iPhone 14 Pro Simulator 캡처](captures/domain_a_02/C01_simulator_harness.png) | 실제 Flutter `LibrarianPage`와 승인 배경·몽글·카운터 독립 레이어. 원본 C01보다 헤더/캐릭터 위치와 대화 문구·패널 조작이 다르므로 **PARTIAL**. |
| F01 | [iPhone 14 Pro Simulator 캡처](captures/domain_a_02/F01_simulator_harness.png) | 실제 Flutter `RestPage`와 원본 방 배경. 침대·창문·가구가 보이며 패널 시작 높이는 원본에 가깝다. LP 카드·자연음 선택·볼륨 UI는 권리/오디오 계약 때문에 **PARTIAL**. |
| 추천·로그인·전체 탭 여정 | 위젯 여정 테스트는 PASS, 시뮬레이터 직접 탭/캡처는 **NOT_RUN** | 컴퓨터 UI 제어 도구의 native pipe가 시작되지 않았다. [가이드](02_DOMAIN_A_DEVICE_VERIFICATION_GUIDE.md)에 직접 조작 절차 기록. |

C01/F01 캡처는 임시 실행 대상에서 **실제 앱 위젯을 시뮬레이터에 올린 독립 화면 캡처**다. 서점에서 직접 탭해 도달한 end-to-end 결과가 아니다. 원본 Team Handoff V2 ZIP과 79개 원본 이미지, 승인 에셋 픽셀은 수정하지 않았다. 키보드·큰 글자·VoiceOver·Reduce Motion의 시뮬레이터 직접 조작은 NOT_RUN.

## 9. 도서 15권 교차 검수

`assets/data/books.reviewed.json`의 catalogVersion `2026.12.05-v1`, 15권 ISBN-13 체크섬은 **15/15 유효**, 중복 없음. [기존 도서 검수 보고서](BOOK_REVIEW_REPORT.md)의 알라딘 대조 외에 아래 자료를 확인했다. 링크된 페이지의 제목/ISBN과 대조했으며, 출판사·출간일 및 실제 책 내용의 전수 독립 검증까지 완료했다는 뜻은 아니다.

| 도서 | 제2 자료 | 판정 |
| --- | --- | --- |
| 불편한 편의점 | [국회도서관](https://dl.nanet.go.kr/search/searchInnerDetail.do?controlNo=MONO12023000031090), [국토연구원 도서관](https://library.krihs.re.kr/library/10140/contents/7624577) | **FAILED:** 앱 `9791161571195`는 전자책 ISBN. 인쇄본 `9791161571188`과 판형 정책을 대영 담당자가 재검토해야 함. |
| 소풍을 빌려드립니다 | [예스24](https://www.yes24.com/product/goods/145401956) | 제목·ISBN 일치, 내용 이유 일부 대조 |
| 당신에게 일시 정지를 권유합니다 | [예스24](https://m.yes24.com/Goods/Detail/94462195) | 제목·ISBN 일치, 내용 이유 일부 대조 |
| 오늘도 흔들리는 중입니다 | [예스24](https://www.yes24.com/Product/Goods/91418297) | 제목·ISBN 일치, 기존 미확인 “산책길 들풀” 근거 발견 |
| 애쓰다 지친 나를 위해 | [짐씨](https://gimssine.com/products/9791196739423) | 제목·ISBN 일치, 휴식/퇴사 맥락 일부 대조 |
| 오전을 사는 이에게 오후도 미래다 | [출판사 해외 소개](https://pub-mediabox-storage.rxweb-prd.com/exhibitor/products/exh-bb015436-7352-431b-b052-f6fff7df00f1/product-documents/pro-380429a1-cb65-4df8-ba25-fb38e548463d/53217b2b-fa6a-4dce-a849-1332ca685fd9.pdf) | 제목·ISBN 일치, 내용 전수 미검증 |
| 마음은 아직 수습입니다 | [국회도서관](https://dl.nanet.go.kr/detail/MONO12026000034330), [예스24](https://www.yes24.com/product/goods/189806336) | 제목·ISBN 일치, 내용 이유 일부 대조 |
| 출근길 심리학 | [예스24](https://m.yes24.com/Goods/Detail/124767764) | 제목·ISBN 일치, 내용 이유 일부 대조 |
| 숲속의 자본주의자 | [예스24](https://www.yes24.com/product/goods/102165662) | 제목·ISBN 일치, 내용 이유 일부 대조 |
| 다정함이 인격이다 | [예스24](https://www.yes24.com/product/goods/141505575) | 제목·ISBN 일치, 내용 이유 일부 대조 |
| 한 공기의 사랑, 아낌의 인문학 | [예스24](https://www.yes24.com/product/goods/91101316) | 제목·ISBN 일치, 내용 이유 일부 대조 |
| 상냥한 사람 | [예스24](https://m.yes24.com/goods/detail/74975811) | 제목·ISBN 일치, 내용 이유 일부 대조 |
| 나에게 더 잘해주고 싶다 | [KAIST 도서관](https://library.kaist.ac.kr/search/ctlgSearch/posesn/view.do?bibctrlno=846777&ty=B) | 제목·ISBN 일치, 내용 전수 미검증 |
| 약한 게 아니라 아팠던 것이다 | [예스24](https://m.yes24.com/goods/detail/136275159), [문체부](https://www.mcst.go.kr/site/s_culture/book/bookView.jsp?pDetailSeq=1442) | 제목·ISBN 일치, 내용 이유 일부 대조 |
| 나답게 산다는 것 | [예스24](https://www.yes24.com/Product/Goods/127009640) | 제목·ISBN 일치, 기존 미확인 철학 커뮤니케이터 맥락 확인 |

**대영 담당 수정 제안:** 『불편한 편의점』의 앱 ISBN, 해당 판형·출간일, 서버 시드와 카탈로그 버전을 함께 검토한다. `9791161571188`은 벚꽃 에디션으로 표시되므로 앱이 어떤 인쇄본을 대표할지 먼저 결정해야 한다. UUID를 무단 변경하거나 앱 JSON/시드를 여기서 고치지 않았다. 이 문제는 도서 공개/추천 출시 차단 요소다. 감정 태그·휴식 목적·개인화 추천 이유의 전체 책 내용 근거는 사람 최종 리뷰가 남는다.

## 10. 실기기·보안 및 팀 인터페이스

`xcrun devicectl list devices`에 실제 iPhone은 없고 시뮬레이터만 연결되어 있어 Keychain 실기기 저장·재실행·갱신·삭제, 기기 간 전환, 청취는 **NOT_RUN**. [실기기 검증 가이드](02_DOMAIN_A_DEVICE_VERIFICATION_GUIDE.md)를 제공한다. 개발용 로컬 스택에서만 합성 계정을 사용했고 실제 운영 Supabase, 사용자 개인정보, 원격 migration은 건드리지 않았다. 로그·캐시·백업 삭제 기간과 동의 철회 전 기록 처리는 미확정이다.

대영 담당에게 필요한 계약: F01 진입/종료는 기존 `_openRest` → `RestPage` 경로, `AudioController`의 music/nature 채널과 `SfxScope`는 유지한다. 음원 소스 ID/사용 권리가 검토되기 전 재생 버튼은 비활성화된다. 개인 방의 볼륨 설정, 장면별 BGM/SFX, 앱 생명주기 오디오 정책은 대영 담당이며 이번 PR은 해당 파일을 바꾸지 않는다. #37의 이력 schema가 병합되면 Domain A가 별도 Repository PR을 작성한다. 도서 ISBN 수정은 대영의 원본 카탈로그·시드 소유권을 따른다.

## 11. 최종 품질 게이트 및 남은 위험

| 검증 명령/항목 | 결과 |
| --- | --- |
| `dart format --output=none --set-exit-if-changed` (변경 Dart 4개) | VERIFIED: 0 files changed |
| `flutter analyze --no-pub` | VERIFIED: No issues found |
| `flutter test --no-pub --reporter expanded` | VERIFIED: **735 PASS / 0 FAIL / 3 SKIP** |
| 실제 env의 Flutter 로컬 통합 테스트 3건 | VERIFIED: **3 PASS / 0 FAIL**, 위 표의 개별 실행 |
| develop 기준 `supabase test db` | VERIFIED: **60 PASS** |
| #37 SQL을 격리 스택에만 추가한 `supabase test db` | VERIFIED: **88 PASS** |
| 기존 Auth/Data API 보안 | VERIFIED: **71 PASS** |
| #37 이력 직접 API A/B 보안 | VERIFIED: **14 PASS** |
| `flutter build ios --simulator --debug --no-pub` | VERIFIED: `Runner.app` 빌드 성공, 기본 앱 설치·A02 기동 |
| 시뮬레이터 C01/F01 독립 화면 빌드·기동·캡처 | VERIFIED, 전체 여정은 NOT_RUN |
| `git diff --check`, 변경 범위·원본 에셋·비밀 정보 | VERIFIED: diff 오류 없음, 팀원 영역·원본 에셋 변경 없음, 변경 텍스트에서 비밀키 패턴 미발견 |
| 실기기/운영 DB/추천 이력 Dart 서버 연동 | NOT_RUN/BLOCKED |

남은 출시 차단 요소: #37 병합·리뷰, ISBN 판형 오류, 음악/자연음 권리와 소스, 직접 조작한 전체 여정, iPhone Keychain·개인정보 삭제·잔여 JWT 보안 게이트, 대화 원문 운영 저장 정책 승인. 테스트 개수가 늘어난 것만으로 이 위험이 해소되지는 않는다.

## 12. 재현 명령·브랜치·인계

실행한 핵심 명령: `git fetch origin --prune`; `git merge-tree --write-tree origin/develop origin/feature/domain-b-recommendation-history`; `flutter test --no-pub --reporter expanded`; `flutter test --no-pub --dart-define=LOCAL_SUPABASE_URL=... --dart-define=LOCAL_SUPABASE_KEY=...` (로컬 테스트 3개 각각); `flutter analyze --no-pub`; `flutter build ios --simulator --debug --no-pub`; `xcrun simctl install/launch/io screenshot`; `supabase --workdir /private/tmp/pogeunmungo-domain-a-completion-stack migration up`; `supabase --workdir ... test db`; 직접 API 스크립트; `git diff --check`. 키 값은 명령 예시에 포함하지 않는다.

이번 변경은 같은 `feature/librarian-user-data-completion` 브랜치와 기존 Draft PR #42에 추가한다. 기능·테스트 커밋은 `9dc2d0d9393e2fea11fb48651f98ddf8202da457`이다. 최종 HEAD SHA는 문서 커밋의 자기 참조가 불가능하므로 PR `headRefOid`와 최종 인계 메시지에 기록한다. 원격 develop 병합은 상대 리뷰와 사용자 최종 검토 전까지 하지 않는다.
