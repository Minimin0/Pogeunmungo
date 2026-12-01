import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/catalog/data/http_transport.dart';
import 'package:pogeunmungo/features/catalog/data/kakao_book_search_repository.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

const _apiKey = 'test-key-not-real';

/// 요청을 기록하고, 정해 둔 응답이나 예외를 순서대로 돌려주는 전송 대역.
class _FakeTransport implements HttpTransport {
  _FakeTransport(this._responses);

  final List<Object> _responses;
  final requests = <({Uri uri, Map<String, String> headers})>[];

  @override
  Future<HttpTransportResponse> get(
    Uri uri, {
    Map<String, String> headers = const {},
  }) async {
    requests.add((uri: uri, headers: headers));
    final next =
        _responses[requests.length <= _responses.length
            ? requests.length - 1
            : _responses.length - 1];
    if (next is HttpTransportResponse) return next;
    throw next;
  }
}

HttpTransportResponse _ok(Object body) =>
    HttpTransportResponse(200, body is String ? body : jsonEncode(body));

Map<String, Object?> _doc({
  Object? title = '위로의 미술관',
  Object? authors = const ['저자 하나'],
  Object? publisher = '빅피시',
  Object? isbn = '1191825140 9791191825145',
  Object? datetime = '2022-07-04T00:00:00.000+09:00',
  Object? thumbnail = 'https://search1.kakaocdn.net/thumb/R120x174.q85/a.jpg',
  Object? url = 'https://search.daum.net/search?w=bookpage&bookId=1',
}) => {
  'title': title,
  'authors': authors,
  'publisher': publisher,
  'isbn': isbn,
  'datetime': datetime,
  'thumbnail': thumbnail,
  'url': url,
  'contents': '소개 문구는 쓰지 않는다',
  'price': 16000,
  'status': '정상',
};

Map<String, Object?> _body(
  List<Object?> documents, {
  int pageable = 20,
  bool isEnd = false,
}) => {
  'meta': {'total_count': 100, 'pageable_count': pageable, 'is_end': isEnd},
  'documents': documents,
};

KakaoBookSearchRepository _repo(
  _FakeTransport transport, {
  String apiKey = _apiKey,
}) => KakaoBookSearchRepository(apiKey: apiKey, transport: transport);

DomainFailure _failure<T>(Result<T> result) => result.failureOrNull!;

void main() {
  group('request', () {
    test('calls the Daum book search endpoint with the key header', () async {
      final transport = _FakeTransport([
        _ok(_body([_doc()])),
      ]);

      await _repo(transport).search('위로', page: 2, size: 5);

      final request = transport.requests.single;
      expect(request.uri.scheme, 'https');
      expect(request.uri.host, 'dapi.kakao.com');
      expect(request.uri.path, '/v3/search/book');
      expect(request.uri.queryParameters, {
        'query': '위로',
        'page': '2',
        'size': '5',
      });
      expect(request.headers['Authorization'], 'KakaoAK $_apiKey');
    });

    test('trims the query', () async {
      final transport = _FakeTransport([_ok(_body([]))]);

      await _repo(transport).search('  위로  ');

      expect(transport.requests.single.uri.queryParameters['query'], '위로');
    });

    test('defaults to the first page of ten', () async {
      final transport = _FakeTransport([_ok(_body([]))]);

      await _repo(transport).search('위로');

      final query = transport.requests.single.uri.queryParameters;
      expect(query['page'], '1');
      expect(query['size'], '10');
    });
  });

  group('input checks', () {
    for (final query in ['', '   ', '\n\t']) {
      test(
        'rejects the blank query "${query.replaceAll('\n', r'\n')}"',
        () async {
          final transport = _FakeTransport([_ok(_body([]))]);

          final result = await _repo(transport).search(query);

          expect(_failure(result).code, DomainErrorCode.invalidInput);
          expect(_failure(result).retryable, isFalse);
          expect(transport.requests, isEmpty);
        },
      );
    }

    test('rejects a query longer than 100 characters', () async {
      final transport = _FakeTransport([_ok(_body([]))]);

      final result = await _repo(transport).search('가' * 101);

      expect(_failure(result).code, DomainErrorCode.invalidInput);
      expect(transport.requests, isEmpty);
    });

    test('accepts a query of exactly 100 characters', () async {
      final transport = _FakeTransport([_ok(_body([]))]);

      final result = await _repo(transport).search('가' * 100);

      expect(result.isSuccess, isTrue);
      expect(transport.requests, hasLength(1));
    });

    for (final (page, size) in [(0, 10), (51, 10), (1, 0), (1, 51), (-1, 10)]) {
      test('rejects page $page size $size', () async {
        final transport = _FakeTransport([_ok(_body([]))]);

        final result = await _repo(transport)
            .search('위로', page: page, size: size);

        expect(_failure(result).code, DomainErrorCode.invalidInput);
        expect(transport.requests, isEmpty);
      });
    }

    for (final (page, size) in [(1, 1), (50, 50)]) {
      test('accepts the limit page $page size $size', () async {
        final transport = _FakeTransport([_ok(_body([]))]);

        final result = await _repo(transport)
            .search('위로', page: page, size: size);

        expect(result.isSuccess, isTrue);
      });
    }

    test('fails without calling the network when the key is empty', () async {
      final transport = _FakeTransport([_ok(_body([]))]);

      final result = await _repo(transport, apiKey: '').search('위로');

      expect(_failure(result).code, DomainErrorCode.forbidden);
      expect(_failure(result).retryable, isFalse);
      expect(transport.requests, isEmpty);
    });
  });

  group('parsing', () {
    test('reads the bibliographic fields', () async {
      final transport = _FakeTransport([
        _ok(_body([_doc()])),
      ]);

      final page = (await _repo(transport).search('위로')).valueOrNull!;

      final book = page.books.single;
      expect(book.title, '위로의 미술관');
      expect(book.authors, ['저자 하나']);
      expect(book.publisher, '빅피시');
      expect(book.isbn13, '9791191825145');
      expect(book.isbn10, '1191825140');
      expect(book.publishedDate, '2022-07-04');
      expect(
        book.thumbnailUrl,
        'https://search1.kakaocdn.net/thumb/R120x174.q85/a.jpg',
      );
      expect(
        book.detailUrl,
        'https://search.daum.net/search?w=bookpage&bookId=1',
      );
    });

    test('keeps the order of the documents', () async {
      final transport = _FakeTransport([
        _ok(_body([_doc(title: '첫째'), _doc(title: '둘째'), _doc(title: '셋째')])),
      ]);

      final page = (await _repo(transport).search('책')).valueOrNull!;

      expect([for (final b in page.books) b.title], ['첫째', '둘째', '셋째']);
    });

    test('reports whether more pages exist from is_end', () async {
      final more = _FakeTransport([
        _ok(_body([_doc()], isEnd: false)),
      ]);
      final last = _FakeTransport([
        _ok(_body([_doc()], isEnd: true)),
      ]);

      expect((await _repo(more).search('책')).valueOrNull!.hasMore, isTrue);
      expect((await _repo(last).search('책')).valueOrNull!.hasMore, isFalse);
    });

    test('reports the pageable count as the total', () async {
      final transport = _FakeTransport([
        _ok(_body([_doc()], pageable: 37)),
      ]);

      final page = (await _repo(transport).search('책')).valueOrNull!;

      expect(page.totalCount, 37);
    });

    test('an empty result is a success with no books', () async {
      final transport = _FakeTransport([_ok(_body([], isEnd: true))]);

      final result = await _repo(transport).search('없는책');

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull!.books, isEmpty);
      expect(result.valueOrNull!.hasMore, isFalse);
    });

    test('does not carry the blurb or the price', () async {
      final transport = _FakeTransport([
        _ok(_body([_doc()])),
      ]);

      final book = (await _repo(transport).search('책'))
          .valueOrNull!
          .books
          .single;

      expect(book.toString(), isNot(contains('소개 문구')));
      expect(book.toString(), isNot(contains('16000')));
    });

    test('trims the title, publisher and authors', () async {
      final transport = _FakeTransport([
        _ok(
          _body([
            _doc(title: '  제목  ', publisher: ' 출판사 ', authors: [' 저자 ']),
          ]),
        ),
      ]);

      final book = (await _repo(transport).search('책'))
          .valueOrNull!
          .books
          .single;

      expect(book.title, '제목');
      expect(book.publisher, '출판사');
      expect(book.authors, ['저자']);
    });

    test('skips documents without a usable title', () async {
      final transport = _FakeTransport([
        _ok(
          _body([
            _doc(title: ''),
            _doc(title: '   '),
            _doc(title: null),
            _doc(title: 7),
            _doc(title: '남는 책'),
          ]),
        ),
      ]);

      final page = (await _repo(transport).search('책')).valueOrNull!;

      expect([for (final b in page.books) b.title], ['남는 책']);
    });

    test('skips entries that are not objects', () async {
      final transport = _FakeTransport([
        _ok(_body(['문자열', 3, null, _doc(title: '남는 책')])),
      ]);

      final page = (await _repo(transport).search('책')).valueOrNull!;

      expect([for (final b in page.books) b.title], ['남는 책']);
    });

    test('ignores authors that are missing or not strings', () async {
      final transport = _FakeTransport([
        _ok(
          _body([
            _doc(title: '가', authors: null),
            _doc(title: '나', authors: '문자열'),
            _doc(title: '다', authors: ['하나', 3, '', '  ', null, '둘']),
          ]),
        ),
      ]);

      final books = (await _repo(transport).search('책')).valueOrNull!.books;

      expect(books[0].authors, isEmpty);
      expect(books[1].authors, isEmpty);
      expect(books[2].authors, ['하나', '둘']);
    });

    test('a missing publisher becomes null', () async {
      final transport = _FakeTransport([
        _ok(
          _body([
            _doc(publisher: ''),
            _doc(publisher: null),
            _doc(publisher: 3),
          ]),
        ),
      ]);

      final books = (await _repo(transport).search('책')).valueOrNull!.books;

      expect([for (final b in books) b.publisher], [null, null, null]);
    });
  });

  group('isbn', () {
    Future<({String? isbn10, String? isbn13})> parse(Object? isbn) async {
      final transport = _FakeTransport([
        _ok(_body([_doc(isbn: isbn)])),
      ]);
      final book = (await _repo(transport).search('책'))
          .valueOrNull!
          .books
          .single;
      return (isbn10: book.isbn10, isbn13: book.isbn13);
    }

    test('splits the space separated pair', () async {
      final isbn = await parse('1191825140 9791191825145');
      expect(isbn.isbn10, '1191825140');
      expect(isbn.isbn13, '9791191825145');
    });

    test('accepts the ISBN-13 first', () async {
      final isbn = await parse('9791191825145 1191825140');
      expect(isbn.isbn10, '1191825140');
      expect(isbn.isbn13, '9791191825145');
    });

    test('accepts an ISBN-13 only', () async {
      final isbn = await parse('9791191825145');
      expect(isbn.isbn10, isNull);
      expect(isbn.isbn13, '9791191825145');
    });

    test('accepts an ISBN-10 only', () async {
      final isbn = await parse('1191825140');
      expect(isbn.isbn10, '1191825140');
      expect(isbn.isbn13, isNull);
    });

    test('drops a value whose checksum is wrong', () async {
      final isbn = await parse('1191825141 9791191825146');
      expect(isbn.isbn10, isNull);
      expect(isbn.isbn13, isNull);
    });

    test('keeps the valid one when the other is wrong', () async {
      final isbn = await parse('1191825141 9791191825145');
      expect(isbn.isbn10, isNull);
      expect(isbn.isbn13, '9791191825145');
    });

    for (final value in ['', '   ', null, 7, 'abc']) {
      test('treats $value as no isbn', () async {
        final isbn = await parse(value);
        expect(isbn.isbn10, isNull);
        expect(isbn.isbn13, isNull);
      });
    }
  });

  group('date and links', () {
    Future<ExternalBookFields> parse({
      Object? datetime,
      Object? thumbnail,
      Object? url,
    }) async {
      final transport = _FakeTransport([
        _ok(
          _body([
            _doc(
              datetime: datetime ?? '',
              thumbnail: thumbnail ?? '',
              url: url ?? '',
            ),
          ]),
        ),
      ]);
      final book = (await _repo(transport).search('책'))
          .valueOrNull!
          .books
          .single;
      return (
        date: book.publishedDate,
        thumb: book.thumbnailUrl,
        link: book.detailUrl,
      );
    }

    test('keeps only the date part of the publish time', () async {
      expect(
        (await parse(datetime: '1999-12-31T00:00:00.000+09:00')).date,
        '1999-12-31',
      );
    });

    test('drops a date that does not parse', () async {
      expect((await parse(datetime: '언젠가')).date, isNull);
      expect(
        (await parse(datetime: '2022-13-40T00:00:00.000+09:00')).date,
        isNull,
      );
      expect((await parse(datetime: '')).date, isNull);
    });

    test('keeps an https thumbnail', () async {
      expect(
        (await parse(thumbnail: 'https://a.example/t.jpg')).thumb,
        'https://a.example/t.jpg',
      );
    });

    test('drops a thumbnail that is not https', () async {
      expect((await parse(thumbnail: 'http://a.example/t.jpg')).thumb, isNull);
      expect((await parse(thumbnail: 'javascript:alert(1)')).thumb, isNull);
      expect((await parse(thumbnail: 'file:///etc/passwd')).thumb, isNull);
      expect((await parse(thumbnail: '')).thumb, isNull);
    });

    test('keeps an https detail link only', () async {
      expect(
        (await parse(url: 'https://search.daum.net/x')).link,
        'https://search.daum.net/x',
      );
      expect((await parse(url: 'http://search.daum.net/x')).link, isNull);
      expect((await parse(url: 'javascript:alert(1)')).link, isNull);
    });
  });

  group('failures', () {
    Future<DomainFailure> failFor(Object response) async {
      final transport = _FakeTransport([response]);
      return _failure(await _repo(transport).search('위로'));
    }

    test('400 is an invalid input that cannot be retried', () async {
      final failure = await failFor(HttpTransportResponse(400, '{}'));
      expect(failure.code, DomainErrorCode.invalidInput);
      expect(failure.retryable, isFalse);
    });

    for (final status in [401, 403]) {
      test('$status is forbidden and cannot be retried', () async {
        final failure = await failFor(HttpTransportResponse(status, '{}'));
        expect(failure.code, DomainErrorCode.forbidden);
        expect(failure.retryable, isFalse);
      });
    }

    for (final status in [429, 500, 502, 503]) {
      test('$status is a retryable network problem', () async {
        final failure = await failFor(HttpTransportResponse(status, '{}'));
        expect(failure.code, DomainErrorCode.networkUnavailable);
        expect(failure.retryable, isTrue);
      });
    }

    test('other statuses are unknown', () async {
      final failure = await failFor(HttpTransportResponse(404, '{}'));
      expect(failure.code, DomainErrorCode.unknown);
      expect(failure.retryable, isFalse);
    });

    test('a socket error is a retryable network problem', () async {
      final failure = await failFor(const SocketException('offline'));
      expect(failure.code, DomainErrorCode.networkUnavailable);
      expect(failure.retryable, isTrue);
    });

    test('a timeout is a retryable network problem', () async {
      final failure = await failFor(TimeoutException('slow'));
      expect(failure.code, DomainErrorCode.networkUnavailable);
      expect(failure.retryable, isTrue);
    });

    test('a TLS error is a retryable network problem', () async {
      final failure = await failFor(const HandshakeException('tls'));
      expect(failure.code, DomainErrorCode.networkUnavailable);
    });

    test('a dropped connection is a retryable network problem', () async {
      final failure = await failFor(const HttpException('connection closed'));
      expect(failure.code, DomainErrorCode.networkUnavailable);
      expect(failure.retryable, isTrue);
    });

    test('any other error is unknown', () async {
      final failure = await failFor(StateError('boom'));
      expect(failure.code, DomainErrorCode.unknown);
    });

    for (final body in [
      'not json',
      '[]',
      '"text"',
      '{}',
      '{"documents": "x"}',
      '{"documents": []}',
      '{"meta": {}, "documents": []}',
      '{"meta": {"is_end": "no", "pageable_count": 1}, "documents": []}',
      '{"meta": {"is_end": true, "pageable_count": "1"}, "documents": []}',
    ]) {
      test('a 200 with the body $body is unknown', () async {
        final failure = await failFor(HttpTransportResponse(200, body));
        expect(failure.code, DomainErrorCode.unknown);
        expect(failure.retryable, isFalse);
      });
    }

    test('never leaks the key, the body or the exception text', () async {
      for (final response in <Object>[
        HttpTransportResponse(401, 'secret-body $_apiKey'),
        HttpTransportResponse(200, 'secret-body $_apiKey'),
        StateError('secret-error $_apiKey'),
        SocketException('secret-socket $_apiKey'),
      ]) {
        final failure = await failFor(response);
        final text = failure.toString();
        expect(text, isNot(contains(_apiKey)));
        expect(text, isNot(contains('secret')));
      }
    });
  });

  test('the repository does not print the key', () {
    final text = _repo(_FakeTransport([])).toString();

    expect(text, isNot(contains(_apiKey)));
  });
}

typedef ExternalBookFields = ({String? date, String? thumb, String? link});
