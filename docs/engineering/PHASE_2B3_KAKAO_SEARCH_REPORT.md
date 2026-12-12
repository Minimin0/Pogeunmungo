# Phase 2-B3 · 카카오 책 검색 연동 보고서

검증일: 2026-11-30 · 브랜치: `feature/kakao-book-search`(`feature/catalog`, PR #9 위에 쌓음) · SDK: Flutter 3.47.2 / Dart 3.13.2

**범위:** 카카오 Daum 책 검색 API로 "직접 도서 검색" 결과를 가져오는 데이터 계층. 화면(검색 UI)·라우트 연결·출처 표기 UI는 **이 PR에 없다**.

## 결정 배경

- **추천은 검수 카탈로그, 직접 검색은 외부 API.** 사서가 소개하는 책은 직접 검수한 로컬 목록(`CatalogRepository`)이다. 카카오 결과는 검수·감정 태그·고정 ID가 없어서 추천에 쓰지 않는다. 그래서 별도 모델 `ExternalBook`을 둔다(검수 `Book`과 섞지 않는다).
- **영구 저장 금지.** 카카오 운영정책 답변(데브톡)은 영구 저장·자체 DB 구축을 허용하지 않고 일시적 캐시만 허용한다. 이 구현은 결과를 파일·책장·서버에 저장하지 않고 메모리 캐시도 두지 않는다.
- **알라딘 OpenAPI는 2026-11-01부터 종료**, 네이버 책 검색은 종료 보도가 있었고(공식 공지 미확인), 교보·YES24는 공개 API를 확인하지 못했다. 국립중앙도서관 키는 신청 후 승인 대기 중이며 추천용 검수 목록은 승인 뒤 별도 PR에서 다룬다.

## 구현

| 파일 | 내용 |
|---|---|
| `domain/external_book.dart` | `ExternalBook`(제목·저자·출판사·ISBN10/13·출간일·표지·상세 링크), `ExternalBookPage`(목록·다음 쪽 여부·전체 건수) |
| `domain/external_book_search_repository.dart` | `ExternalBookSearchRepository.search(query, {page, size})` 계약 |
| `data/http_transport.dart` | `HttpTransport` 계약과 `dart:io` 기반 `IoHttpTransport`(제한 시간 8초, 새 패키지 없음) |
| `data/kakao_book_search_repository.dart` | 카카오 호출·응답 해석·오류 변환. `kakaoRestApiKeyFromEnvironment` |

- **요청:** `GET https://dapi.kakao.com/v3/search/book`, 헤더 `Authorization: KakaoAK <키>`. 검색어는 앞뒤 공백을 자르고 1~100자, `page` 1~50, `size` 1~50이 아니면 네트워크 호출 없이 `invalidInput`이다.
- **응답:** 제목이 없는 항목은 건너뛴다. ISBN은 공백으로 나뉜 값을 체크섬으로 검증해 ISBN-10/13으로 나누고 틀린 값은 버린다. 출간일은 날짜 부분만 쓰고, 표지·상세 링크는 **https만** 허용한다(iOS는 http를 기본 차단). 소개 문구(`contents`)와 가격은 읽지 않는다.
- **오류 변환:** 400 → `invalidInput`, 401·403·키 없음 → `forbidden`, 429·5xx·소켓·TLS·시간 초과 → `networkUnavailable`(재시도 가능), 그 외·해석 실패 → `unknown`. 메시지에 키·응답 본문·예외 문자열을 담지 않는다.
- **키 전달:** 소스에 넣지 않는다. 로컬 `.env`(git 제외)에 `KAKAO_REST_API_KEY=<값>`을 두고 아래처럼 빌드·실행한다. 키가 비어 있으면 검색은 `forbidden`으로 실패한다.

```bash
flutter run --dart-define-from-file=.env
```

## 검증 결과

| 항목 | 결과 |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 통과 |
| `flutter analyze` | 이슈 0 |
| `flutter test` | 230개 통과 (신규 카카오·전송 테스트 포함) |
| `git diff --check` | 통과 |
| 변경 감지 점검(mutation) 19건 | 19건 모두 감지(1건은 아래 보강 후) |
| 실제 카카오 호출(임시 스크립트, 삭제함) | 4개 검색어 정상 파싱, 잘못된 키는 `forbidden` |
| `--dart-define-from-file=.env`로 키 전달(길이만 확인) | 플래그 있으면 32자, 없으면 0 |
| 시뮬레이터 실행 / 실기기 / 검색 화면 | **NOT RUN** (화면 없음) |

## 테스트 중 발견·보강

- `HttpException`(연결 끊김)을 던지는 테스트가 없어서 "`HttpException`을 `unknown`으로 바꾸는" 변경이 살아남았다 → 재시도 가능한 네트워크 문제로 변환하는 테스트를 추가했다.
- 실제 응답에는 저자가 비어 있는 책이 있다(예: `내일, 내가 다시 좋아지고 싶어`). 모델은 빈 저자 목록을 허용하며, 화면은 저자가 없을 때를 처리해야 한다.
- 실제 응답에는 ISBN-13 체크섬은 맞지만 도서 ISBN이 아닌 값(`2011987000172`)이 섞일 수 있다. 값 자체는 체크섬 검증만 한다.

## 미확정·한계

- **키가 앱 안에 들어간다.** `--dart-define`은 앱 바이너리에 키를 넣는다. 시연용 빌드에만 허용되고 **공개 배포에는 쓰면 안 된다**(공개 시 서버 프록시 필요).
- **출처 표기:** 카카오가 표기를 요구하는지 이번에 확인하지 못했다. 국립중앙도서관은 약관상 "국립중앙도서관 OpenAPI" 표기가 필수이므로, 그 API를 쓰는 시점에 표기를 넣는다.
- **개인 책장 저장·유료/광고 앱 사용**에 대한 카카오의 명시적 답변은 없다. 이 PR은 외부 검색 결과를 책장에 저장하지 않는다(책장은 검수 카탈로그의 책만).
- 하루 3만 건(책 검색) 쿼터이며, 증설 절차는 없다고 안내돼 있다. 화면은 429를 "잠시 후 다시" 상태로 처리해야 한다.
- 오프라인에서는 직접 검색이 동작하지 않는다. 검색 화면은 `networkUnavailable`일 때의 안내와 재시도를 설계해야 한다.
- 검색 UI, 라우트(`/book-search`) 연결, 검색 결과 → 검수 카탈로그 책 연결은 후속 PR이다.
