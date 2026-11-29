# 포근문고 로컬 Supabase POC 재현

## 범위

`supabase/config.jsonc`의 `project_id`는 `pogeunmungo-local`이며 API/DB는 각각 55321/55322 포트를 사용한다. 기존 `focus-farm-local`(54321/54322 등)과 분리한다. 원격 프로젝트 연결과 배포는 이 절차에 포함하지 않는다.

## 준비 및 실행

1. 저장소 루트에서 `supabase --version`, `docker info`, `docker ps --format '{{.Names}} {{.Ports}}'`로 CLI, Docker 및 포트 충돌을 확인한다.
2. `supabase start --exclude realtime,storage-api,imgproxy,postgres-meta,studio,edge-runtime,logflare,vector,supavisor,mailpit`를 실행한다. 로컬 Auth, PostgreSQL, Data API, API 게이트웨이만 필요하다. CLI 버전에 따라 제외 대상 이름이 달라지면 `supabase start --help`를 먼저 확인한다.
3. `docker ps --format '{{.Names}} {{.Ports}}'`에서 **`pogeunmungo-local`** 컨테이너와 55321/55322 포트를 확인한다. 다른 프로젝트의 컨테이너를 중지하지 않는다.
4. POC 전용 DB임을 다시 확인한 뒤 `supabase db reset`을 실행한다. 이 명령은 현재 프로젝트의 **로컬 데이터 전체를 지운다**. `--remote`를 붙이지 않는다. 출력에서 `Applying migration ...`을 확인한다. POC 마이그레이션은 `supabase/migrations/`에 있다. `seed.sql`은 비어 있고 테스트 fixture는 `supabase/tests/`의 트랜잭션 안에 있으며 롤백된다.
5. `supabase test db`, `supabase db lint`, `supabase db advisors`를 실행한다.
6. `python3 tool/poc_backend_api_test.py`로 로컬 Auth 및 Data API를 확인한다. 이 테스트는 `example.invalid` 가상 계정을 로컬 DB에 생성한다. 출력에는 계정 비밀번호와 키를 포함하지 않는다.

## Flutter 시뮬레이터 POC

`supabase status --output-format json`의 **로컬** `API_URL`과 `PUBLISHABLE_KEY`만 개인 임시 JSON 파일에 `POC_SUPABASE_URL`, `POC_SUPABASE_KEY`로 넣는다. 파일은 저장소 밖에 만들고 권한을 `0600`으로 제한한다. `SECRET_KEY`, `SERVICE_ROLE_KEY`, JWT secret은 앱에 전달하지 않는다. 상태 출력 전체를 터미널이나 보고서에 붙여 넣지 않는다.

`flutter run -t lib/poc/backend/main.dart -d 391C5C0B-7F29-4F7E-BAFA-A6EA9FCBECCD --dart-define-from-file=<개인 임시 JSON 경로>`로 실행한다. POC 화면은 가상 계정으로 가입, 본인 동의 행 조회 및 로그아웃 결과만 보여준다. 기본 앱은 `flutter run`으로 별도 확인한다.

iOS 시뮬레이터에서는 Mac의 `127.0.0.1:55321`에 접근할 수 있다. 실제 iPhone은 `localhost`가 기기 자신을 가리키므로 Mac의 LAN 주소, 방화벽 및 디버그 전용 비보안 HTTP 허용 전략을 따로 검증해야 한다. 이 POC의 실기기 연결은 검증되지 않았다.

## 주의

로컬 Auth 설정의 이메일 확인 생략은 POC 전용이다. 제품 회원가입 정책, 대화 보존/철회, 계정 삭제, 백업 보존은 확정하지 않는다. `supabase stop`도 프로젝트 식별자를 확인한 후 실행한다. 다른 Supabase 프로젝트의 컨테이너, 볼륨, 설정은 변경하지 않는다.
