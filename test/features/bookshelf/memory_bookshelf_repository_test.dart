import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/bookshelf/data/memory_bookshelf_repository.dart';
import 'package:pogeunmungo/features/bookshelf/domain/bookshelf_item.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/messages/messages_ko.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

const _version = '2026.11.30-synthetic';
const _bookA = '11111111-1111-4111-8111-111111111111';
const _bookB = '22222222-2222-4222-8222-222222222222';
const _retired = '33333333-3333-4333-8333-333333333333';
const _draft = '44444444-4444-4444-8444-444444444444';
const _unknown = '99999999-9999-4999-8999-999999999999';
const _userA = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _userB = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

String _fixture() =>
    File('test/fixtures/catalog_synthetic.json').readAsStringSync();

CatalogRepository _catalog() =>
    LocalCatalogRepository(loader: () async => _fixture());

/// 호출할 때마다 1초씩 늘어나는 시계.
DateTime Function() _clock() {
  var seconds = 0;
  return () => DateTime.utc(2026, 11, 30, 9, 0, seconds++);
}

DomainFailure _failure<T>(Result<T> result) => result.failureOrNull!;

({MemoryBookshelfRepository repo, StreamController<String?> users}) _make({
  CatalogRepository? catalog,
  String? initialUserId,
  DateTime Function()? clock,
}) {
  final users = StreamController<String?>.broadcast(sync: true);
  addTearDown(users.close);
  final repo = MemoryBookshelfRepository(
    catalog: catalog ?? _catalog(),
    userChanges: users.stream,
    initialUserId: initialUserId,
    clock: clock ?? _clock(),
  );
  addTearDown(repo.dispose);
  return (repo: repo, users: users);
}

Future<List<String>> _ids(MemoryBookshelfRepository repo) async => [
  for (final item in (await repo.list()).valueOrNull!) item.bookId,
];

/// 응답을 [gate]가 열릴 때까지 미루는 카탈로그.
class _GatedCatalog implements CatalogRepository {
  _GatedCatalog(this._inner, this.gate);

  final CatalogRepository _inner;
  final Future<void> gate;

  @override
  Future<Result<String>> catalogVersion() async {
    await gate;
    return _inner.catalogVersion();
  }

  @override
  Future<Result<List<Book>>> list() async {
    await gate;
    return _inner.list();
  }

  @override
  Future<Result<Book>> getById(String id) async {
    await gate;
    return _inner.getById(id);
  }
}

/// 항상 읽기에 실패하는 카탈로그.
CatalogRepository _brokenCatalog() => LocalCatalogRepository(
  loader: () async => throw const FileSystemException('x'),
);

void main() {
  group('list and save', () {
    test('starts empty', () async {
      final h = _make();

      expect((await h.repo.list()).valueOrNull, isEmpty);
    });

    test('saves a recommendable book as a guest item', () async {
      final h = _make();

      final result = await h.repo.save(
        bookId: _bookA,
        catalogVersion: _version,
      );

      final item = result.valueOrNull!;
      expect(item.bookId, _bookA);
      expect(item.userId, isNull);
      expect(item.isGuest, isTrue);
      expect(item.savedAt.isUtc, isTrue);
      expect(await _ids(h.repo), [_bookA]);
    });

    test('lists the most recently saved book first', () async {
      final h = _make();

      await h.repo.save(bookId: _bookA, catalogVersion: _version);
      await h.repo.save(bookId: _bookB, catalogVersion: _version);

      expect(await _ids(h.repo), [_bookB, _bookA]);
    });

    test('puts the later save first when timestamps are equal', () async {
      final h = _make(clock: () => DateTime.utc(2026, 11, 30));

      await h.repo.save(bookId: _bookA, catalogVersion: _version);
      await h.repo.save(bookId: _bookB, catalogVersion: _version);

      expect(await _ids(h.repo), [_bookB, _bookA]);
    });

    test('returns an unmodifiable snapshot', () async {
      final h = _make();
      await h.repo.save(bookId: _bookA, catalogVersion: _version);
      final snapshot = (await h.repo.list()).valueOrNull!;

      await h.repo.save(bookId: _bookB, catalogVersion: _version);

      expect(snapshot, hasLength(1));
      expect(() => snapshot.clear(), throwsUnsupportedError);
    });
  });

  group('save rejections', () {
    test(
      'a duplicate is a non-retryable conflict and changes nothing',
      () async {
        final h = _make();
        await h.repo.save(bookId: _bookA, catalogVersion: _version);

        final failure = _failure(
          await h.repo.save(bookId: _bookA, catalogVersion: _version),
        );

        expect(failure.code, DomainErrorCode.conflict);
        expect(failure.retryable, isFalse);
        expect(await _ids(h.repo), [_bookA]);
      },
    );

    test('an unknown book is a retryable catalogMismatch', () async {
      final h = _make();

      final failure = _failure(
        await h.repo.save(bookId: _unknown, catalogVersion: _version),
      );

      expect(failure.code, DomainErrorCode.catalogMismatch);
      expect(failure.retryable, isTrue);
      expect(await _ids(h.repo), isEmpty);
    });

    test('a different catalog version is a catalogMismatch', () async {
      final h = _make();

      final failure = _failure(
        await h.repo.save(bookId: _bookA, catalogVersion: 'older-version'),
      );

      expect(failure.code, DomainErrorCode.catalogMismatch);
      expect(await _ids(h.repo), isEmpty);
    });

    test('a malformed book id is invalid input', () async {
      final h = _make();

      for (final id in ['', 'not-a-uuid', _bookA.replaceAll('-', '')]) {
        final failure = _failure(
          await h.repo.save(bookId: id, catalogVersion: _version),
        );
        expect(failure.code, DomainErrorCode.invalidInput, reason: '"$id"');
      }
    });

    test('retired and unreviewed books cannot be newly saved', () async {
      final h = _make();

      for (final id in [_retired, _draft]) {
        final failure = _failure(
          await h.repo.save(bookId: id, catalogVersion: _version),
        );
        expect(
          failure.code,
          id == _retired
              ? DomainErrorCode.invalidInput
              : DomainErrorCode.catalogMismatch,
          reason: id,
        );
        if (id == _retired) {
          expect(failure.messageKey, MessageKeys.bookNotFound);
        }
      }
      expect(await _ids(h.repo), isEmpty);
    });

    test('a catalog read failure is passed on and saves nothing', () async {
      final h = _make(catalog: _brokenCatalog());

      final failure = _failure(
        await h.repo.save(bookId: _bookA, catalogVersion: _version),
      );

      expect(failure.code, DomainErrorCode.storageFailure);
      expect(failure.retryable, isTrue);
      expect(await _ids(h.repo), isEmpty);
    });
  });

  group('remove', () {
    test('removes only the given book', () async {
      final h = _make();
      await h.repo.save(bookId: _bookA, catalogVersion: _version);
      await h.repo.save(bookId: _bookB, catalogVersion: _version);

      final result = await h.repo.remove(_bookA);

      expect(result.isSuccess, isTrue);
      expect(await _ids(h.repo), [_bookB]);
    });

    test('is idempotent for a book that is not on the shelf', () async {
      final h = _make();

      expect((await h.repo.remove(_bookA)).isSuccess, isTrue);
      expect((await h.repo.remove('not-a-uuid')).isSuccess, isTrue);
    });

    test('a removed book can be saved again', () async {
      final h = _make();
      await h.repo.save(bookId: _bookA, catalogVersion: _version);
      await h.repo.remove(_bookA);

      final result = await h.repo.save(
        bookId: _bookA,
        catalogVersion: _version,
      );

      expect(result.isSuccess, isTrue);
    });
  });

  group('auth changes', () {
    test('items carry the signed-in user id', () async {
      final h = _make(initialUserId: _userA);

      final item = (await h.repo.save(
        bookId: _bookA,
        catalogVersion: _version,
      )).valueOrNull!;

      expect(item.userId, _userA);
    });

    test('rejects an initial user id that is not a canonical UUID', () {
      final users = StreamController<String?>.broadcast();
      addTearDown(users.close);

      expect(
        () => MemoryBookshelfRepository(
          catalog: _catalog(),
          userChanges: users.stream,
          initialUserId: 'user-1',
        ),
        throwsArgumentError,
      );
    });

    test('signing in clears the guest shelf without merging it', () async {
      final h = _make();
      await h.repo.save(bookId: _bookA, catalogVersion: _version);

      h.users.add(_userA);

      expect(await _ids(h.repo), isEmpty);
      final item = (await h.repo.save(
        bookId: _bookB,
        catalogVersion: _version,
      )).valueOrNull!;
      expect(item.userId, _userA);
      expect(await _ids(h.repo), [_bookB]);
    });

    test('switching from user A to user B leaves nothing of A', () async {
      final h = _make(initialUserId: _userA);
      await h.repo.save(bookId: _bookA, catalogVersion: _version);

      h.users.add(_userB);

      expect(await _ids(h.repo), isEmpty);
      await h.repo.save(bookId: _bookB, catalogVersion: _version);
      h.users.add(_userA);
      expect(await _ids(h.repo), isEmpty);
    });

    test('signing out clears the shelf and returns to guest items', () async {
      final h = _make(initialUserId: _userA);
      await h.repo.save(bookId: _bookA, catalogVersion: _version);

      h.users.add(null);

      expect(await _ids(h.repo), isEmpty);
      final item = (await h.repo.save(
        bookId: _bookA,
        catalogVersion: _version,
      )).valueOrNull!;
      expect(item.userId, isNull);
    });

    test('a repeated event for the same user keeps the shelf', () async {
      final h = _make(initialUserId: _userA);
      await h.repo.save(bookId: _bookA, catalogVersion: _version);

      h.users.add(_userA);

      expect(await _ids(h.repo), [_bookA]);
    });

    test(
      'an invalid user id clears the shelf instead of keeping old data',
      () async {
        final h = _make(initialUserId: _userA);
        await h.repo.save(bookId: _bookA, catalogVersion: _version);

        h.users.add('user-1');

        expect(await _ids(h.repo), isEmpty);
      },
    );

    test('a stream error does not clear or break the shelf', () async {
      final h = _make();
      await h.repo.save(bookId: _bookA, catalogVersion: _version);

      h.users.addError(StateError('boom'));

      expect(await _ids(h.repo), [_bookA]);
    });

    test('a save that finishes after a user switch is dropped', () async {
      final gate = Completer<void>();
      final h = _make(catalog: _GatedCatalog(_catalog(), gate.future));

      final pending = h.repo.save(bookId: _bookA, catalogVersion: _version);
      h.users.add(_userA);
      gate.complete();
      final result = await pending;

      expect(_failure(result).code, DomainErrorCode.forbidden);
      expect(await _ids(h.repo), isEmpty);
    });
  });

  group('dispose', () {
    test('stops listening and later calls fail without throwing', () async {
      final h = _make();
      await h.repo.save(bookId: _bookA, catalogVersion: _version);

      h.repo.dispose();
      h.users.add(_userA);

      expect(_failure(await h.repo.list()).code, DomainErrorCode.unknown);
      expect(
        _failure(await h.repo.save(bookId: _bookB, catalogVersion: _version))
            .code,
        DomainErrorCode.unknown,
      );
      expect(
        _failure(await h.repo.remove(_bookA)).code,
        DomainErrorCode.unknown,
      );
    });

    test('is safe to call twice', () async {
      final h = _make();

      h.repo.dispose();

      expect(() => h.repo.dispose(), returnsNormally);
    });
  });

  test('BookshelfItem values stay valid UTC UUID items', () async {
    final h = _make(initialUserId: _userA);
    await h.repo.save(bookId: _bookA, catalogVersion: _version);

    final items = (await h.repo.list()).valueOrNull!;

    expect(items.single, isA<BookshelfItem>());
    expect(items.single.savedAt.isUtc, isTrue);
  });
}
