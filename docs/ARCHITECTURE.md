# 아키텍처 및 데이터 흐름

## 1. 모듈 구성

Feature 기반 구조로 화면과 ViewModel(presentation), 기능 규칙(domain), 저장소/외부 연동(data)을 가능한 범위에서 분리합니다. 모든 기능이 동일한 계층을 가지는 엄격한 Clean Architecture 구현이라고 주장하지 않습니다.

```mermaid
flowchart TD
 A[main.dart / bootstrap] --> B[PogeunmungoApp]
 B --> C[GuestJourneyPage / routes]
 B --> D[AppServices]
 C --> E[Widgets / ViewModels]
 E --> F[Domain rules]
 E --> D
 D --> G[Repository / AudioPort]
 G --> H[Bundled JSON / session memory]
 G --> I[Local Supabase]
 G --> J[just_audio / iOS]
```

[Bootstrap](../lib/app/bootstrap.dart) · [앱](../lib/app/pogeunmungo_app.dart) · [AppServices](../lib/app/app_services.dart)

## 2. 추천 데이터 흐름

[카탈로그 Repository](../lib/features/catalog/data/local_catalog_repository.dart)는 번들 JSON을 읽고 검수·버전 상태를 확인합니다. [DialogueMachine](../lib/features/librarian/domain/dialogue_machine.dart)의 감정·휴식 목적·선택 장르가 [RecommendationEngine](../lib/features/recommendation/domain/recommendation_engine.dart)으로 전달됩니다. 추천 결과는 추천 UI에서 수락·재추천할 수 있고 상세 카드를 거쳐 책장에 보관할 수 있습니다.

앱 전체에서 같은 카탈로그와 책장 Repository를 사용해 화면 간 도서 식별자를 일관되게 유지합니다.

## 3. 저장 방식의 구분

| 데이터 | 실제 제품 연결 | DB 기반 |
| --- | --- | --- |
| 도서 15권 | 번들 JSON | 도서 seed 및 테이블 존재 |
| 책장 | 세션 메모리 | 테이블 및 RLS 존재, 서버 Repository 미연결 |
| 게스트 추천 이력 | 세션 메모리 | 서버 사용하지 않음 |
| 로그인 추천 이력 | 명시적인 로컬 Supabase | 사용자별 RLS 및 응답 제약 |
| 대화 기록/환경설정 | 명시적인 로컬 Supabase에서 저장 기능 활성 | 동의 검사, Realtime, 삭제 |
| 함께 듣는 방 | LocalTogetherRoomSource | 가상 참여자 기반 시연 |

[AppServices](../lib/app/app_services.dart) · [추천 이력 Repository](../lib/features/recommendation/data/supabase_recommendation_history_repository.dart) · [책장 Repository](../lib/features/bookshelf/data/memory_bookshelf_repository.dart) · [함께 듣는 방](../lib/features/together/domain/together_room.dart)

## 4. 인증과 개인정보

iOS에서 유효한 URL과 publishable key가 설정되면 Supabase Auth와 Keychain 저장소를 연결합니다. 로컬 개인 데이터 Repository는 loopback(127.0.0.1 또는 localhost)에서만 주입합니다. 운영 URL에 로그인하더라도 운영 개인정보 저장이 자동 활성화되지 않습니다.

개인정보 저장 동의는 기본 거부 방향으로 처리하고, Realtime 연결·준비 상태 및 서버 동의를 확인합니다. RLS·세션 및 사용자 전환 검증은 로컬 QA 기록에 한정합니다. 추천 기록은 대화 저장 동의와 별개이며 운영 정책은 확정하지 않았습니다.

[Keychain](../lib/features/auth/data/keychain_session_storage.dart) · [개인정보 저장소](../lib/features/settings/data/supabase_private_data_repository.dart) · [DB migration](../supabase/migrations/) · [보안 계약](engineering/SECURITY_CONTRACT.md)

## 5. 트레이드오프

- 2D 레이어 기반 2.5D 구현은 Flutter 위젯과 이동 알고리즘을 직접 활용할 수 있으나 실제 3D 물리 엔진은 아닙니다.
- 검수 카탈로그 기반 추천은 설명 가능하고 재현 가능하지만 도서 수와 태그 범위에 제한됩니다.
- 앱 내 메모리 책장은 서버 의존성을 줄이지만 앱 재시작 이후 영구 보존을 보장하지 않습니다.
- 일부 이름 기반 라우트에는 초기 placeholder가 남아 있고, 실제 제품 여정은 GuestJourneyPage에서 연결합니다.
- 초기 PoC와 역사적 개발 문서는 학습·검증 근거로 보존합니다. 최종 제품과 혼동하지 않습니다.
