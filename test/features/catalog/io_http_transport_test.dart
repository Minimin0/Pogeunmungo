import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/catalog/data/http_transport.dart';

/// 요청을 기록하고 정해 둔 응답을 주는 로컬 서버.
class _Server {
  _Server._(this._server);

  final HttpServer _server;
  final requests = <HttpRequest>[];
  final headers = <String, String?>{};
  int status = 200;
  String body = '{}';
  Duration delay = Duration.zero;

  static Future<_Server> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final wrapper = _Server._(server);
    server.listen((request) async {
      wrapper.requests.add(request);
      wrapper.headers['authorization'] = request.headers.value('authorization');
      wrapper.headers['x-extra'] = request.headers.value('x-extra');
      if (wrapper.delay > Duration.zero) {
        await Future<void>.delayed(wrapper.delay);
      }
      request.response
        ..statusCode = wrapper.status
        ..headers.contentType = ContentType.json
        ..add(utf8.encode(wrapper.body));
      await request.response.close();
    });
    return wrapper;
  }

  Uri uri([String query = '']) => Uri.parse(
    'http://${_server.address.host}:${_server.port}/v3/search/book$query',
  );

  Future<void> close() => _server.close(force: true);
}

void main() {
  late _Server server;

  setUp(() async => server = await _Server.start());
  tearDown(() async => server.close());

  test('returns the status and the utf-8 body', () async {
    server.status = 200;
    server.body = '{"title":"위로의 미술관"}';

    final response = await IoHttpTransport().get(server.uri());

    expect(response.statusCode, 200);
    expect(response.body, '{"title":"위로의 미술관"}');
  });

  test('returns an error status instead of throwing', () async {
    server.status = 429;
    server.body = '{"errorType":"RateLimit"}';

    final response = await IoHttpTransport().get(server.uri());

    expect(response.statusCode, 429);
    expect(response.body, contains('RateLimit'));
  });

  test('sends the headers and the encoded query', () async {
    await IoHttpTransport().get(
      server.uri('?query=${Uri.encodeQueryComponent('위로')}'),
      headers: {'Authorization': 'KakaoAK abc', 'X-Extra': 'yes'},
    );

    expect(server.headers['authorization'], 'KakaoAK abc');
    expect(server.headers['x-extra'], 'yes');
    expect(server.requests.single.uri.queryParameters['query'], '위로');
    expect(server.requests.single.method, 'GET');
  });

  test('times out when the server is too slow', () async {
    server.delay = const Duration(milliseconds: 400);

    final transport = IoHttpTransport(
      timeout: const Duration(milliseconds: 80),
    );

    await expectLater(
      transport.get(server.uri()),
      throwsA(isA<TimeoutException>()),
    );
  });

  test('a refused connection throws a socket exception', () async {
    final dead = server.uri();
    await server.close();

    await expectLater(
      IoHttpTransport().get(dead),
      throwsA(isA<SocketException>()),
    );
  });

  test('can be used again after a request', () async {
    final transport = IoHttpTransport();

    final first = await transport.get(server.uri());
    final second = await transport.get(server.uri());

    expect(first.statusCode, 200);
    expect(second.statusCode, 200);
  });
}
