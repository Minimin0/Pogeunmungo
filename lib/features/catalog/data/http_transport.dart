import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// HTTP 응답. 오류 상태도 던지지 않고 그대로 돌려주며, 해석은 호출 측이 한다.
class HttpTransportResponse {
  const HttpTransportResponse(this.statusCode, this.body);

  final int statusCode;
  final String body;
}

/// 외부 API 호출용 최소 전송 계약. 테스트에서는 대역으로 바꾼다.
///
/// 네트워크 실패는 `SocketException`·`HandshakeException`·`HttpException`·
/// `TimeoutException`으로 던진다.
abstract interface class HttpTransport {
  Future<HttpTransportResponse> get(
    Uri uri, {
    Map<String, String> headers = const {},
  });
}

/// `dart:io`의 [HttpClient]로 GET을 보내는 전송. 외부 패키지를 쓰지 않는다.
class IoHttpTransport implements HttpTransport {
  IoHttpTransport({this.timeout = const Duration(seconds: 8)});

  /// 연결과 전체 응답 수신 각각에 적용하는 제한 시간.
  final Duration timeout;

  @override
  Future<HttpTransportResponse> get(
    Uri uri, {
    Map<String, String> headers = const {},
  }) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      return await _get(client, uri, headers).timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }

  Future<HttpTransportResponse> _get(
    HttpClient client,
    Uri uri,
    Map<String, String> headers,
  ) async {
    final request = await client.getUrl(uri);
    headers.forEach(request.headers.set);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    return HttpTransportResponse(response.statusCode, body);
  }
}
