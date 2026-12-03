import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/shared/messages/messages_ko.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

const _retiredId = '33333333-3333-4333-8333-333333333333';
const _draftId = '44444444-4444-4444-8444-444444444444';
const _firstId = '11111111-1111-4111-8111-111111111111';

String _fixture() =>
    File('test/fixtures/catalog_synthetic.json').readAsStringSync();

/// 호출 횟수를 세는 로더.
class _Loader {
  _Loader(this.responses);

  /// 호출 순서대로 쓰는 응답(문자열이면 성공, 그 외는 던진다).
  final List<Object> responses;
  int calls = 0;

  Future<String> call() async {
    final response =
        responses[calls < responses.length ? calls : responses.length - 1];
    calls++;
    if (response is String) return response;
    throw response;
  }
}

DomainFailure _failure<T>(Result<T> result) => result.failureOrNull!;

void main() {
  group('loading', () {
    test('reads the catalog version', () async {
      final repo = LocalCatalogRepository(loader: _Loader([_fixture()]).call);

      final result = await repo.catalogVersion();

      expect(result.valueOrNull, '2026.11.30-synthetic');
    });

    test('lists only reviewed active books', () async {
      final repo = LocalCatalogRepository(loader: _Loader([_fixture()]).call);

      final books = (await repo.list()).valueOrNull!;

      expect(books, hasLength(2));
      expect(books.every((b) => b.isRecommendable), isTrue);
    });

    test('exposes an unmodifiable list', () async {
      final repo = LocalCatalogRepository(loader: _Loader([_fixture()]).call);

      final books = (await repo.list()).valueOrNull!;

      expect(() => books.clear(), throwsUnsupportedError);
    });

    test('loads once and serves later calls from memory', () async {
      final loader = _Loader([_fixture()]);
      final repo = LocalCatalogRepository(loader: loader.call);

      await repo.list();
      await repo.catalogVersion();
      await repo.getById(_firstId);

      expect(loader.calls, 1);
    });

    test('shares one load between simultaneous calls', () async {
      final loader = _Loader([_fixture()]);
      final repo = LocalCatalogRepository(loader: loader.call);

      final results = await Future.wait([
        repo.list(),
        repo.catalogVersion(),
        repo.getById(_firstId),
      ]);

      expect(loader.calls, 1);
      expect(results.every((r) => r.isSuccess), isTrue);
    });

    test('does not load until it is asked', () {
      final loader = _Loader([_fixture()]);
      LocalCatalogRepository(loader: loader.call);

      expect(loader.calls, 0);
    });
  });

  group('getById', () {
    test('returns a book by id', () async {
      final repo = LocalCatalogRepository(loader: _Loader([_fixture()]).call);

      final book = (await repo.getById(_firstId)).valueOrNull;

      expect(book?.title, '합성 도서 1 (테스트 전용)');
    });

    test('still returns a retired book for existing shelves', () async {
      final repo = LocalCatalogRepository(loader: _Loader([_fixture()]).call);

      final book = (await repo.getById(_retiredId)).valueOrNull;

      expect(book, isNotNull);
      expect(book!.isActive, isFalse);
    });

    test('does not expose an unreviewed book by id', () async {
      final repo = LocalCatalogRepository(loader: _Loader([_fixture()]).call);
      final failure = _failure(await repo.getById(_draftId));
      expect(failure.code, DomainErrorCode.invalidInput);
      expect(failure.messageKey, MessageKeys.bookNotFound);
    });

    test(
      'fails with invalidInput and the not-found message for an unknown id',
      () async {
        final repo = LocalCatalogRepository(loader: _Loader([_fixture()]).call);

        final failure = _failure(
          await repo.getById('99999999-9999-4999-8999-999999999999'),
        );

        expect(failure.code, DomainErrorCode.invalidInput);
        expect(failure.messageKey, MessageKeys.bookNotFound);
        expect(failure.retryable, isFalse);
      },
    );

    test('treats a malformed or blank id like an unknown id', () async {
      final repo = LocalCatalogRepository(loader: _Loader([_fixture()]).call);

      for (final id in [
        '',
        ' ',
        'not-a-uuid',
        _firstId.replaceAll('-', ''),
        '{$_firstId}',
        ' $_firstId',
      ]) {
        final failure = _failure(await repo.getById(id));
        expect(failure.code, DomainErrorCode.invalidInput, reason: '"$id"');
        expect(failure.messageKey, MessageKeys.bookNotFound, reason: '"$id"');
      }
    });
  });

  group('load failures', () {
    test('maps a loader error to a retryable storage failure', () async {
      final repo = LocalCatalogRepository(
        loader: _Loader([const FileSystemException('missing asset')]).call,
      );

      for (final result in [
        await repo.list(),
        await repo.catalogVersion(),
        await repo.getById(_firstId),
      ]) {
        final failure = _failure(result);
        expect(failure.code, DomainErrorCode.storageFailure);
        expect(failure.retryable, isTrue);
      }
    });

    test('maps malformed catalog data to a non-retryable failure', () async {
      final repo = LocalCatalogRepository(
        loader: _Loader(['{"catalogVersion": "v", "books": "nope"}']).call,
      );

      final failure = _failure(await repo.list());

      expect(failure.code, DomainErrorCode.unknown);
      expect(failure.retryable, isFalse);
    });

    test('maps invalid JSON text to a non-retryable failure', () async {
      final repo = LocalCatalogRepository(loader: _Loader(['{not json']).call);

      expect(_failure(await repo.list()).code, DomainErrorCode.unknown);
    });

    test('does not leak raw error text into the failure', () async {
      final repo = LocalCatalogRepository(
        loader: _Loader([Exception('secret path /Users/x/books.json')]).call,
      );

      final failure = _failure(await repo.list());

      expect(failure.toString(), isNot(contains('secret')));
      expect(failure.messageKey, isNot(contains('secret')));
    });

    test('does not cache a failure, so the next call retries', () async {
      final loader = _Loader([Exception('boom'), _fixture()]);
      final repo = LocalCatalogRepository(loader: loader.call);

      expect((await repo.list()).isSuccess, isFalse);
      expect((await repo.list()).isSuccess, isTrue);

      expect(loader.calls, 2);
    });

    test('simultaneous callers all see the same failed attempt', () async {
      final loader = _Loader([Exception('boom'), _fixture()]);
      final repo = LocalCatalogRepository(loader: loader.call);

      final first = await Future.wait([repo.list(), repo.catalogVersion()]);

      expect(first.every((r) => !r.isSuccess), isTrue);
      expect(loader.calls, 1);
      expect((await repo.list()).isSuccess, isTrue);
    });

    test(
      'a loader that throws synchronously is retried on the next call',
      () async {
        var calls = 0;
        final repo = LocalCatalogRepository(
          loader: () {
            calls++;
            if (calls == 1) throw StateError('sync failure');
            return Future.value(_fixture());
          },
        );

        expect(
          _failure(await repo.list()).code,
          DomainErrorCode.storageFailure,
        );
        expect((await repo.list()).isSuccess, isTrue);
        expect(calls, 2);
      },
    );

    test('a loader that completes later does not break callers', () async {
      final completer = Completer<String>();
      final repo = LocalCatalogRepository(loader: () => completer.future);

      final pending = repo.list();
      completer.complete(_fixture());

      expect((await pending).isSuccess, isTrue);
    });
  });
}
