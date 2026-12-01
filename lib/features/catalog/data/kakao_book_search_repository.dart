import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../shared/catalog/validators.dart';
import '../../../shared/result/domain_failure.dart';
import '../../../shared/result/result.dart';
import '../domain/external_book.dart';
import '../domain/external_book_search_repository.dart';
import 'http_transport.dart';

/// 빌드할 때 `--dart-define-from-file=.env`로 넘기는 카카오 REST API 키.
/// 소스·저장소에 값을 넣지 않는다. 비어 있으면 검색이 `forbidden`으로 실패한다.
const kakaoRestApiKeyFromEnvironment = String.fromEnvironment(
  'KAKAO_REST_API_KEY',
);

/// 카카오 Daum 책 검색 API(`/v3/search/book`)로 도서를 검색한다.
///
/// - 결과는 **저장하지 않는다**(운영정책상 영구 저장·자체 DB 구축 금지). 메모리 캐시도
///   두지 않는다.
/// - 소개 문구(`contents`)와 가격은 읽지 않는다.
/// - 실패 메시지에 키·응답 본문·예외 문자열을 담지 않는다.
class KakaoBookSearchRepository implements ExternalBookSearchRepository {
  KakaoBookSearchRepository({required this._apiKey, required this._transport});

  static const maxQueryLength = 100;
  static const maxPage = 50;
  static const maxSize = 50;

  final String _apiKey;
  final HttpTransport _transport;

  @override
  Future<Result<ExternalBookPage>> search(
    String query, {
    int page = 1,
    int size = 10,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty ||
        trimmed.length > maxQueryLength ||
        page < 1 ||
        page > maxPage ||
        size < 1 ||
        size > maxSize) {
      return Failure(DomainFailure.of(DomainErrorCode.invalidInput));
    }
    if (_apiKey.isEmpty) {
      return Failure(DomainFailure.of(DomainErrorCode.forbidden));
    }

    final uri = Uri.https('dapi.kakao.com', '/v3/search/book', {
      'query': trimmed,
      'page': '$page',
      'size': '$size',
    });

    final HttpTransportResponse response;
    try {
      response = await _transport.get(
        uri,
        headers: {'Authorization': 'KakaoAK $_apiKey'},
      );
    } on TimeoutException {
      return _failure(DomainErrorCode.networkUnavailable);
    } on SocketException {
      return _failure(DomainErrorCode.networkUnavailable);
    } on HandshakeException {
      return _failure(DomainErrorCode.networkUnavailable);
    } on HttpException {
      return _failure(DomainErrorCode.networkUnavailable);
    } catch (_) {
      return _failure(DomainErrorCode.unknown);
    }

    return switch (response.statusCode) {
      200 => _parse(response.body),
      400 => _failure(DomainErrorCode.invalidInput),
      401 || 403 => _failure(DomainErrorCode.forbidden),
      429 || >= 500 && < 600 => _failure(DomainErrorCode.networkUnavailable),
      _ => _failure(DomainErrorCode.unknown),
    };
  }

  Result<ExternalBookPage> _parse(String body) {
    final Object? json;
    try {
      json = jsonDecode(body);
    } catch (_) {
      return _failure(DomainErrorCode.unknown);
    }
    if (json is! Map<String, Object?>) {
      return _failure(DomainErrorCode.unknown);
    }
    final meta = json['meta'];
    final documents = json['documents'];
    if (meta is! Map<String, Object?> || documents is! List<Object?>) {
      return _failure(DomainErrorCode.unknown);
    }
    final isEnd = meta['is_end'];
    final pageable = meta['pageable_count'];
    if (isEnd is! bool || pageable is! int) {
      return _failure(DomainErrorCode.unknown);
    }

    final books = <ExternalBook>[];
    for (final document in documents) {
      if (document is! Map<String, Object?>) continue;
      final book = _book(document);
      if (book != null) books.add(book);
    }
    return Success(
      ExternalBookPage(books: books, hasMore: !isEnd, totalCount: pageable),
    );
  }

  ExternalBook? _book(Map<String, Object?> document) {
    final title = _text(document['title']);
    if (title == null) return null;

    String? isbn10;
    String? isbn13;
    final isbnField = document['isbn'];
    if (isbnField is String) {
      for (final part in isbnField.split(RegExp(r'\s+'))) {
        final isbn = normalizeIsbn(part);
        if (isbn == null) continue;
        if (isbn.length == 13) isbn13 ??= isbn;
        if (isbn.length == 10) isbn10 ??= isbn;
      }
    }

    final authors = document['authors'];
    return ExternalBook(
      title: title,
      authors: [
        if (authors is List<Object?>)
          for (final author in authors) ?_text(author),
      ],
      publisher: _text(document['publisher']),
      isbn10: isbn10,
      isbn13: isbn13,
      publishedDate: _date(document['datetime']),
      thumbnailUrl: _httpsUrl(document['thumbnail']),
      detailUrl: _httpsUrl(document['url']),
    );
  }

  /// 앞뒤 공백을 자른 비어 있지 않은 문자열. 아니면 null.
  String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// ISO 8601 시각에서 `yyyy-MM-dd`만 취한다. 해석하지 못하면 null.
  String? _date(Object? value) {
    if (value is! String || value.length < 10) return null;
    final date = value.substring(0, 10);
    return isValidIsoDate(date) ? date : null;
  }

  String? _httpsUrl(Object? value) {
    final text = _text(value);
    if (text == null) return null;
    final uri = Uri.tryParse(text);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return text;
  }

  Failure<ExternalBookPage> _failure(DomainErrorCode code) =>
      Failure(DomainFailure.of(code));

  /// 키를 노출하지 않는다.
  @override
  String toString() => 'KakaoBookSearchRepository()';
}
