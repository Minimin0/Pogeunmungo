# Phase 1-D 보안·개인정보 계약 제안

**상태: 팀 승인 대기.** [제품 명세](../PRODUCT_SPEC_V2.md), [DB 계약](DATABASE_CONTRACT.md), [실측 보고](PHASE_1D_CONTRACT_REPORT.md)에 의존한다. 아래의 정책은 제안이며 배포 설정으로 확정되지 않았다.

## 경계와 권한

- 게스트는 로컬 경험과 검수된 공개 도서만 이용한다. 개인 데이터는 `authenticated` GRANT와 `auth.uid()` RLS의 두 단계로 제한한다. `user_metadata`를 권한 판단에 쓰지 않는다. 클라이언트에는 공개 키만 둔다. 서비스/관리자 키는 앱·로그·저장소에 넣지 않는다.
- 직접 Data API에도 앱과 동일한 소유권·동의 규칙이 적용되어야 한다. A/B 양방향 CRUD, 사용자 ID 위조, 소유권 변경, 부모 참조를 응답 코드·반환 행·실제 변경 여부로 확인한다. 관리자 DB 삭제는 cascade 검증 수단일 뿐 일반 사용자 RLS의 근거가 아니다.
- 현재 POC `poc_conversations`는 원문 컬럼이 없다. 동의 철회 뒤 세션 UPDATE 허용은 잠재 설계 위험이며 현재 원문 유출 결함으로 분류하지 않는다. 반면 발급된 access JWT가 로그아웃 후 계속 쓰이는 것은 로컬에서 재현된 **잔여 접근 위험**이다. [Supabase 공식 sign-out 설명](https://supabase.com/docs/guides/auth/signout)과 일치한다.

## 세션과 단말 저장

- 설치된 `supabase_flutter 2.18.3`의 `Supabase.initialize` 기본값은 `persistSession=true`이며 `SharedPreferencesLocalStorage`에 세션 JSON을 저장한다(`lib/src/supabase.dart`, `local_storage.dart` 확인). iOS shared_preferences 저장은 보안 저장소로 간주하지 않는다. 제품은 `LocalStorage` 구현을 Keychain 기반 저장소로 교체하는 방안을 권장한다. 플러그인 선정·실기기 마이그레이션과 삭제 검증 뒤 결정하며 이 단계에서 의존성을 추가하지 않는다.
- 로그아웃과 계정 전환은 SDK signOut, 저장 세션 삭제 확인, 인증 스트림 갱신, 사용자별 Repository/화면/이미지 캐시·구독 해제, 메모리의 대화·추천 임시값 폐기를 한 흐름으로 취급한다. 앱 재시작·오프라인·실패 재시도 테스트가 필요하다. 로그에 토큰·원문·개인 ID를 남기지 않는다.
- 로컬 설정 `jwt_expiry=3600`초는 Supabase [기본 1시간 안내](https://supabase.com/docs/guides/auth/sessions)와 일치한다. 로그아웃은 refresh token을 폐기하지만 이미 발급된 access JWT는 `exp`까지 유효하다. 즉시 폐기가 요구되면 만료 시간을 적절히 줄이고 민감한 쓰기에는 JWT `session_id`의 `auth.sessions` 존재 여부를 서버에서 확인하는 경로를 승인 후 설계한다. 5분 미만 만료는 공식 문서의 권고와 충돌하므로 임의 설정하지 않는다. 계정 삭제 뒤 기존 JWT 자체는 유효해도 삭제된 사용자 FK/RLS 행이 없어 개인 데이터 반환이 없어야 한다.

## 저장 동의와 삭제

- 기본 동의 false. 게스트·미동의 상태에서는 원문을 서버로 보내지 않는다. 저장을 선택한 시점의 대화와 이후 메시지만 저장할지, 이전 메모리 대화를 함께 저장할지는 팀 합의가 필요하다. 저장된 과거 원문은 추천 입력에 자동 사용하지 않는다.
- 철회 즉시 신규 원문 INSERT/UPDATE를 차단한다. 기존 기록을 즉시 삭제할지 보존할지 선택 UX와 정책을 확정해야 한다. 개별·전체 대화 삭제와 계정 삭제는 서버 응답 뒤 재조회·로컬 캐시 제거까지 검증한다.
- 동의 철회와 저장이 경합하면 RLS의 일반 조회만으로 정확한 순서를 보장하지 못할 수 있다. 제품 DB에서 동일 사용자 동의 행 잠금 또는 동등한 직렬화 처리를 구현·재현 테스트한다. 현재 POC에 이 보장은 없다. 백업, 운영 로그, 단말 스냅샷의 보존·삭제 기한은 서비스 운영 계약 전 미확정이다.

## 안전 안내와 검증 범위

POC의 안전 안내 버튼은 사용자가 직접 누르는 경로다. 위기 표현 자동 감지로 보고하지 않는다. 향후 탐지는 오탐·미탐을 포함한 안전 문구와 일반 추천·발화음 중단을 테스트하며 진단·치료나 완전성을 주장하지 않는다. 실제 개인 정보는 테스트에 사용하지 않는다.

**실측:** 로컬 전용 합성 계정 2개로 133개 API assertion, pgTAP 18개, DB lint 및 security advisor 0건. 서명은 맞지만 만료된 합성 JWT와 서명 오류 JWT의 거부를 확인했다. **NOT RUN:** 실제 발급 JWT가 1시간 경과해 만료되는 시험, 동시 저장/철회의 결정적 경합 시험, iPhone Keychain·캐시·로그 잔존, 백업 삭제, 제품 스키마 RLS. 상세 근거와 제한은 [보고서](PHASE_1D_CONTRACT_REPORT.md)에 기록한다.
