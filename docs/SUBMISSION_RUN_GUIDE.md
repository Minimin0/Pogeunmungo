# 제출용 실행 및 재현 가이드

## 1. 기본 실행 (서버 없이 게스트 시연)

macOS, Xcode, Flutter SDK(검증 환경 Flutter 3.47.2 / Dart 3.13.2)가 필요합니다. GitHub private 저장소 접근 권한을 먼저 확인합니다.

```bash
git clone https://github.com/Minimin0/Pogeunmungo.git
cd Pogeunmungo
git switch main
flutter --version
flutter doctor -v
flutter pub get
open -a Simulator
flutter devices
flutter run -d <simulator-device-id>
```

실제 출력된 기기 ID로 치환합니다. 앱 진입점은 lib/main.dart입니다. PoC 진입점을 실행할 필요가 없습니다. 기본 여정은 비로그인 입장 → 서점 이동 → 사서 대화 → 추천/책 카드 → 책장 또는 휴식입니다. 로그인 서버 설정이 없으면 인증 화면은 활성화되지 않습니다.

## 2. 코드 검토 및 기본 테스트

```bash
flutter analyze
flutter test
flutter build ios --simulator --debug
flutter test integration_test/guest_product_journey_test.dart -d <simulator-device-id>
```

별도 서버 환경변수가 필요한 테스트는 기본 실행에서 skip될 수 있습니다. 테스트 수치와 기존 검증 범위는 [최종 테스트 보고서](FINAL_TEST_REPORT.md)를 참고합니다.

## 3. 선택 사항: 로컬 인증 및 개인 기록 시연

Supabase CLI와 Docker가 필요합니다. 프로젝트의 로컬 설정은 [config.jsonc](../supabase/config.jsonc)를 확인하고 다른 프로젝트와 포트 충돌을 피합니다. 로컬 Auth 및 Realtime 등 필요한 서비스가 동작해야 합니다.

```bash
supabase start
supabase status
supabase test db
```

로컬 DB 초기화가 꼭 필요하다면 현재 프로젝트의 로컬 데이터가 지워진다는 점을 확인하고 로컬에만 적용합니다. 운영 서버 연결 및 migration은 하지 않습니다.

저장소 밖 임시 JSON에 로컬 API URL과 publishable key를 입력합니다. 실제 값이나 서비스 역할 키를 저장소·보고서에 남기지 않습니다.

```json
{
  "POGEUNMUNGO_SUPABASE_URL": "http://127.0.0.1:55321",
  "POGEUNMUNGO_SUPABASE_KEY": "sb_publishable_..."
}
```

위 URL은 프로젝트 개발 설정 기준 예시이며 실제 로컬 상태 출력으로 확인합니다. key는 실제 로컬 publishable key로 치환합니다.

```bash
flutter run -d <simulator-device-id> --dart-define-from-file=<outside-repo-json-path>
```

실제 로그인 E2E는 합성 계정과 로컬 환경 설정을 사용합니다. 서버 데이터 연동은 loopback일 때만 활성화되며 실제 iPhone의 localhost는 Mac이 아닌 기기 자신입니다. 실제 iPhone이나 운영 서버의 인증·개인정보 저장 검증을 완료했다고 간주하지 않습니다.

[Bootstrap](../lib/app/bootstrap.dart) · [최종 백엔드 연결 기록](engineering/11_FINAL_BACKEND_WIRING_REPORT.md) · [이전 POC 로컬 설정](engineering/SUPABASE_LOCAL_SETUP.md) (제품 실행과 구분)
