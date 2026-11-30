# Phase 1-D 도메인 계약 제안

**상태: 리뷰 22개 방향 합의·3개 조건부 수용, 세부 타입/보안 정책 및 제품 검증 대기.** [합의 기록](FOUNDATION_REVIEW_DECISIONS.md)을 우선 참조한다. 기준은 [제품 명세](../PRODUCT_SPEC_V2.md)와 [Phase 1-C POC](PHASE_1C3_AUDIO_DIALOGUE_POC_REPORT.md)다. 아래 타입은 제품 설계안이며 `lib/poc` 클래스와 호환성을 약속하지 않는다. P0 구현 전에 두 담당자가 필드·오류·소유권을 승인한다. 공통 의존성은 [DB 계약](DATABASE_CONTRACT.md)과 [보안 계약](SECURITY_CONTRACT.md)이다.

## 인증 — 최민

`AuthSnapshot { userId: String?, expiresAt: DateTime?, status: guest|authenticated|expired }`. `userId`는 정규화된 UUID 문자열이며 게스트에서는 두 선택 필드가 null이다. `AuthSession`은 SDK가 보유하는 내부 세션을 뜻하며 별도 일반 도메인 모델을 만들지 않는다. `accessToken`·refresh token은 Auth Repository/SDK 내부에만 두고 일반 도메인·UI 상태·로그로 전달하지 않는다. 게스트는 로컬 카탈로그·대화·추천·오디오만 이용한다. 인증 상태 스트림은 `signedIn`, `tokenRefreshed`, `signedOut`, `expired`를 전달한다. 계정 전환은 이전 사용자 Repository 구독·화면 상태·캐시를 비우고 새 사용자로 다시 조회한다. 로그아웃 후 게스트 화면으로 복귀하며 서버 개인 데이터 접근은 현재 SDK 세션에 종속된다. 네트워크 오류는 기존 세션을 임의로 다른 사용자로 바꾸지 않고 재시도 상태로 둔다. 테스트: 게스트 접근, A→로그아웃→B 전환 시 A 데이터 없음, 만료·새로고침 실패. **근거:** [로컬 API 검증](PHASE_1D_CONTRACT_REPORT.md); 앱 세션 전환은 NOT RUN.

## 도서 — 노대영, 추천 조회는 최민

`Book { id: String, title: String, author: String, publisher: String?, publishedOn: String?, isbn: String?, catalogVersion: String, reviewStatus: draft|reviewed|rejected, isActive: bool, themes: List<String>, restGoals: List<String>, genres: List<String>, keywords: List<String>, readingBurden: light|medium|heavy, summary: String, recommendationReasons: Map<String,String>, coverAsset: String? }`. `id`는 PostgreSQL `uuid`와 주고받는 소문자 하이픈 포함 정규 UUID 문자열이며 최초 등록 후 변경하지 않는다. `publishedOn`은 `date`의 시간대 없는 `YYYY-MM-DD` 문자열이고 실제 달력 날짜를 검증한다. 네 목록은 DB `text[]`와 JSON 배열로 변환하며 빈/중복 값 검증을 한다. 시간값은 UTC ISO-8601로 직렬화한다. 로컬 JSON과 서버 `books.id`·`catalog_version`이 일치한 경우에만 서버 이력·책장 참조를 쓴다. 검수된 활성 도서만 추천한다. 제목·저자·출판 정보 및 추천 문구는 권리·사실 검수 대상이다. 버전 불일치·ID 미존재는 저장 차단 및 카탈로그 갱신/재시도 안내. 테스트: 중복 ID, 잘못된 UUID/날짜, 누락 버전, 미검수 필터, 양쪽 ID 대조. **합의:** 출판일과 ISBN은 nullable. 실제 15권 목표 및 에셋 권리는 검수 대기. 감정·휴식 목적·장르는 영문 slug와 한글 표시명 분리, 허용 목록은 공통 PR에서 확정. 카탈로그는 단일 버전 JSON 봉투(catalogVersion, books)이며 각 Book의 버전은 동일해야 한다. 로컬 JSON을 원본으로 한다.

## 추천 — 최민

`RecommendationInput { catalogVersion: String, currentTheme: String?, restGoal: String?, genre: String?, maxBurden: ReadingBurden?, excludedBookIds: Set<String>, recentBookIds: List<String> }`. ID는 Book과 같은 UUID 문자열이다. 입력은 현재 세션의 명시적 선택과 비민감 이력만 사용하며 과거 대화 원문은 자동 조회하지 않는다. `RecommendationResult { bookId: String?, score: num?, reason: String?, status: offered|noCandidate|catalogMismatch|safetyRedirect }`; `offered` 때만 ID·점수·검수된 이유가 필수다. 한 번 제안할 때 이력 1행을 만들고 `response=null`로 시작한다. 수락·거절 시 해당 행의 응답만 단회 확정하며, 재추천은 앞 행을 거절로 확정한 뒤 직전 ID를 제외하고 새 제안 행을 만든다. 책장 저장은 별도 사용자 동작이다. 게스트 이력은 메모리에만 둔다. 후보 소진과 최고 점수 0 이하는 `noCandidate`로 직접 탐색을 안내한다. 동점 정책과 최종 가중치는 도서 검수 뒤 확정한다. 테스트: 0점, 빈 후보, 버전 불일치, 제외, 이유와 실제 태그 일치, 응답 중복 변경 차단, 과거 민감 대화 미사용. **근거:** 현재 POC는 태그 불일치와 빈 목록을 null로 처리하지만 실제 도서 품질·이력 쓰기는 NOT RUN.

## 사서 대화 — 최민

`DialogueState = greeting|purposeSelection|emotionInput|clarification|recommendation|retry|safetyGuidance|completed`; `DialogueEvent = begin|talk|quickBook|declineToTalk|selectFeeling|continueToBook|anotherBook|accept|requestSafetyHelp|close`. 이벤트에는 `choiceId: String?`, `text: String?`, `occurredAt: DateTime`을 붙이고 자유 텍스트는 선택 입력이다. 정상 전이: 인사→목적→감정/빠른 책→설명/추천→재추천/완료. `close`는 모든 미완료 상태에서 완료, 안전 안내는 일반 추천·발화음을 중단하고 안전 화면으로 이동한다. 완료 후 모든 이벤트, 상태에 맞지 않는 선택은 거절한다. 대화 거절은 입력을 강제하지 않고 빠른 책/종료를 제시한다. 저장 동의는 별도 `saveConversations: bool`이며 기본 false; 서버 전송은 로그인·동의가 모두 참인 경우만 가능하다. 위기 표현 자동 탐지는 **미구현**이며 버튼 POC를 탐지 성공으로 보지 않는다. 테스트: 허용/금지 전이, 종료, 거절, 동의 전 전송 없음, 안전 전환 시 음성 정지. **근거:** POC 상태 머신·위젯 테스트; 자동 탐지 NOT RUN.

## 개인 책장 — 노대영

`BookshelfItem { userId: String?, bookId: String, savedAt: DateTime }`. ID는 정규 UUID 문자열이다. 게스트 항목은 `userId=null`로 현재 앱 세션 메모리에만 두고 앱 종료 때 사라진다. **합의:** 로그인 전 게스트 책장 초기화를 안내하고 로그인 책장으로 자동 병합하지 않는다. 명시적 가져오기는 P1 후보. 일반 비활성 도서는 기존 책장에 유지하고 신규 추천에서 제외하며 권리·안전 철회 정책은 별도 확정한다. 서버 저장 요청에는 현재 카탈로그 버전을 명시한다(구체적 메서드 시그니처는 공통 PR). Auth 변경 구독으로 캐시·지연 응답을 차단한다. 서버 보관은 로그인 사용자 본인만, `(userId, bookId)`가 고유하다. 추천 수락은 자동 보관하지 않는다. 동일 책 재저장은 중복 상태로 처리한다. 항목 삭제는 해당 연결만 제거하고 도서·추천 이력은 유지한다. 계정 삭제는 모든 항목 연쇄 삭제. 테스트: 게스트 종료/로그인 전환, 중복, A/B 읽기·쓰기·삭제, 도서 삭제/비활성 정책, 로그아웃 캐시 제거. **근거:** POC 복합 PK와 RLS 133개 API 검증; 제품 책장 NOT RUN.

## 공간 — 노대영

`WorldPoint { x: double, y: double }`은 기준 월드 평면 좌표, `ScreenPoint { dx: double, dy: double }`은 현재 viewport의 픽셀 좌표다. 고정 기준 월드에 균일 스케일과 letterbox를 적용하고 화면 터치는 역변환한다. 월드 크기·비율은 디자인 시안 확인 후 확정한다. 변환은 viewport 크기와 콘텐츠 배율을 인자로 받고 클램프/letterbox를 명시한다. 캐릭터 좌표는 발 중심, `collisionBounds: Rect`는 발 주변 물리 영역, `interactionId: String`은 언어 비의존 안정 ID, `interactionRadius: double`은 월드 거리다. 발 y로 깊이 정렬하며 동률 순서를 고정한다. 직접 메뉴는 이동 가능성·장애물과 무관하게 접근한다. 잘못된 좌표·음수 크기·비활성 앱 입력은 이동하지 않는다. 테스트: 여러 화면 비율에서 실제 이동 속도, 충돌/발 정렬, 장애물 우회 여부, 비활성화 입력 해제, 직접 메뉴, iPhone Profile FPS. **근거:** 정규화 좌표 POC 테스트; 화면 비율·실기기 성능 NOT RUN.

## 오디오 — 최민

`AudioChannel = music|nature|effects|voice`; `AudioState { channel: AudioChannel, sourceId: String?, phase: idle|loading|playing|paused|error|disposed, volume: double, muted: bool, loop: bool, errorCode: String?, endsAt: DateTime? }`. `sourceId`, `errorCode`, `endsAt`는 해당 상태에서만 값이 있다. 볼륨은 유한한 0..1, 음소거는 채널 설정을 유지하면서 출력 0, 음악·자연음만 반복한다. play/pause/stop/dispose는 채널별 직렬화하고 dispose 뒤 호출은 오류다. 인터럽트 시작 때 일시정지, 종료 후 자동 재개 여부는 사용자 의도·플랫폼 정책에 따른다. 타이머는 남은 초를 누적하지 않고 절대 종료 시각으로 판정한다. 비동기 플레이어 오류는 `error`로 표출하고 재생 실패 시 소스를 정리한다. 안전 안내 진입 시 일반 대화/voice 채널을 멈춘다. 테스트: 네 채널 독립성, mute, 중복, 실패, dispose, 타이머 재개, 인터럽트. **근거:** POC 5개 오디오 테스트; 비동기 오류 스트림·실기기 청취/AVAudioSession·백그라운드(P1) NOT RUN.

설정 계약 `AudioPreferences { musicVolume: double, natureVolume: double, sfxVolume: double, voiceSfxEnabled: bool }`는 DB `user_preferences`의 동명 snake_case 네 필드와 일치한다. `effects`와 `voice`는 `sfxVolume`을 공유하며 `voiceSfxEnabled=false`면 voice를 재생하지 않는다. 전역 `muted`와 `endsAt`은 현재 세션 상태이며 DB에 저장하지 않는다. 음소거 지속·voice 독립 볼륨은 필요성이 확인되면 팀 합의로 확장한다.

## 공통 오류 반환

합의된 공통 `sealed class Result<T>`를 외부 패키지 없이 정의하며, 한국어 messageKey 상수 맵을 사용한다. 제품 Repository는 성공 `value` 또는 `DomainFailure { code: DomainErrorCode, retryable: bool, messageKey: String }` 중 하나를 반환한다. `code`는 `invalidInput|unauthenticated|forbidden|consentRequired|catalogMismatch|conflict|networkUnavailable|storageFailure|audioFailure|unknown` 중 하나다. 추천 후보 소진은 오류가 아닌 `RecommendationResult.noCandidate`다. `messageKey`는 UI의 현지화 키이고 원문·토큰·서버 예외 문자열을 포함하지 않는다. 내부 예외는 민감값을 제거한 진단 로그로만 처리한다. 예: 버전이 다른 책장 저장→`catalogMismatch`/재시도 가능, 중복 보관→`conflict`, 오프라인 서버 저장→`networkUnavailable`; 직접 검색과 게스트 로컬 흐름은 계속 가능하다. 테스트: 각 실패를 UI 상태에 매핑하고 비밀값이 반환·로그되지 않는지 확인. **상태:** 팀 승인 대기, 제품 구현 NOT RUN.

## 승인 조건

두 담당자가 ID/타입, 로컬·서버 경계, 오류 상태와 테스트 소유자를 리뷰해야 한다. 가중치·세션 저장소·동의 철회 삭제 범위·실제 콘텐츠·오디오 인터럽트 재개 정책은 [팀 가이드](TEAM_DEVELOPMENT_GUIDE.md)의 합의 항목으로 남긴다.

## 선행 공동 PR 추가 계약

A2 추천 이유 키는 감정/휴식 목적/검수 기본 이유를 지원하되 네임스페이스·선택 순서는 공동 PR에서 확정한다. 실제 선정 근거와 일치해야 한다. 공통 라우트·인자·interactionId 및 SfxPlayer 주입 인터페이스(no-op 대역)를 선행 정의한다. 구체적인 ID와 시그니처는 미확정이다. 상세: [합의 기록](FOUNDATION_REVIEW_DECISIONS.md).
