import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/bookshelf/data/memory_bookshelf_repository.dart';
import 'package:pogeunmungo/features/bookshelf/domain/bookshelf_item.dart';
import 'package:pogeunmungo/features/bookshelf/domain/bookshelf_repository.dart';
import 'package:pogeunmungo/features/bookshelf/presentation/bookshelf_view_model.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

const _version = '2026.11.30-synthetic';
const _bookA = '11111111-1111-4111-8111-111111111111';
const _bookB = '22222222-2222-4222-8222-222222222222';
const _userA = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

Map<String, Object?> _fixtureJson() =>
    jsonDecode(File('test/fixtures/catalog_synthetic.json').readAsStringSync())
        as Map<String, Object?>;

CatalogRepository _catalogFrom(Map<String, Object?> json) =>
    LocalCatalogRepository(loader: () async => jsonEncode(json));

CatalogRepository _catalog() => _catalogFrom(_fixtureJson());

/// [change]로 고친 카탈로그 JSON으로 만든 저장소.
CatalogRepository _catalogWith(
  void Function(List<Map<String, Object?>> books) change,
) {
  final json = _fixtureJson();
  final books = [
    for (final b in json['books']! as List) Map<String, Object?>.from(b as Map),
  ];
  change(books);
  json['books'] = books;
  return _catalogFrom(json);
}

DateTime Function() _clock() {
  var seconds = 0;
  return () => DateTime.utc(2026, 11, 30, 9, 0, seconds++);
}

class _Harness {
  _Harness({CatalogRepository? shelfCatalog, CatalogRepository? viewCatalog}) {
    users = StreamController<String?>.broadcast(sync: true);
    memory = MemoryBookshelfRepository(
      catalog: shelfCatalog ?? _catalog(),
      userChanges: users.stream,
      clock: _clock(),
    );
    shelf = flaky = _FlakyShelf(memory);
    vm = BookshelfViewModel(shelf: shelf, catalog: viewCatalog ?? _catalog());
    addTearDown(() {
      vm.dispose();
      memory.dispose();
      users.close();
    });
  }

  late final StreamController<String?> users;
  late final MemoryBookshelfRepository memory;
  late final BookshelfRepository shelf;
  late final _FlakyShelf flaky;
  late final BookshelfViewModel vm;

  Future<void> save(String id) =>
      memory.save(bookId: id, catalogVersion: _version);
}

/// 실패를 주입하고 `list` 응답을 미룰 수 있는 저장소 래퍼.
class _FlakyShelf implements BookshelfRepository {
  _FlakyShelf(this._inner);

  final BookshelfRepository _inner;
  bool failList = false;
  bool failRemove = false;
  final List<Completer<void>> listGates = [];

  @override
  Future<Result<List<BookshelfItem>>> list() async {
    final gate = listGates.isEmpty ? null : listGates.removeAt(0);
    final result = await _inner.list(); // 호출 시점의 데이터를 잡아 둔다
    if (gate != null) await gate.future;
    if (failList) {
      return Failure(DomainFailure.of(DomainErrorCode.storageFailure));
    }
    return result;
  }

  @override
  Future<Result<BookshelfItem>> save({
    required String bookId,
    required String catalogVersion,
  }) => _inner.save(bookId: bookId, catalogVersion: catalogVersion);

  @override
  Future<Result<void>> remove(String bookId) async {
    if (failRemove) {
      return Failure(DomainFailure.of(DomainErrorCode.storageFailure));
    }
    return _inner.remove(bookId);
  }

  @override
  void dispose() => _inner.dispose();
}

/// 카탈로그 버전만 다르게 말하는 카탈로그.
class _OtherVersionCatalog implements CatalogRepository {
  _OtherVersionCatalog(this._inner);

  final CatalogRepository _inner;

  @override
  Future<Result<String>> catalogVersion() async =>
      const Success('other-version');

  @override
  Future<Result<List<Book>>> list() => _inner.list();

  @override
  Future<Result<Book>> getById(String id) => _inner.getById(id);
}

List<String> _bookIds(BookshelfViewModel vm) => [
  for (final e in vm.entries) e.item.bookId,
];

void main() {
  group('loading', () {
    test('starts loading with no entries', () {
      final h = _Harness();

      expect(h.vm.status, BookshelfStatus.loading);
      expect(h.vm.entries, isEmpty);
      expect(h.vm.isEmpty, isFalse);
      expect(h.vm.failure, isNull);
    });

    test('an empty shelf becomes ready and empty', () async {
      final h = _Harness();

      await h.vm.load();

      expect(h.vm.status, BookshelfStatus.ready);
      expect(h.vm.isEmpty, isTrue);
    });

    test('lists saved books newest first with their catalog data', () async {
      final h = _Harness();
      await h.save(_bookA);
      await h.save(_bookB);

      await h.vm.load();

      expect(_bookIds(h.vm), [_bookB, _bookA]);
      expect(h.vm.entries.first.book?.title, '합성 도서 2 (테스트 전용)');
      expect(h.vm.entries.every((e) => e.isAvailable), isTrue);
      expect(h.vm.entries.every((e) => !e.isRetired), isTrue);
      expect(h.vm.isEmpty, isFalse);
    });

    test(
      'a book retired later stays on the shelf and is marked retired',
      () async {
        final h = _Harness(
          viewCatalog: _catalogWith((books) {
            books.firstWhere((b) => b['id'] == _bookA)['isActive'] = false;
          }),
        );
        await h.save(_bookA);

        await h.vm.load();

        final entry = h.vm.entries.single;
        expect(entry.isAvailable, isTrue);
        expect(entry.isRetired, isTrue);
        expect(entry.book?.title, '합성 도서 1 (테스트 전용)');
      },
    );

    test(
      'a book missing from the catalog stays as an unavailable entry',
      () async {
        final h = _Harness(
          viewCatalog: _catalogWith((books) {
            books.removeWhere((b) => b['id'] == _bookB);
          }),
        );
        await h.save(_bookA);
        await h.save(_bookB);

        await h.vm.load();

        expect(_bookIds(h.vm), [_bookB, _bookA]);
        expect(h.vm.entries.first.book, isNull);
        expect(h.vm.entries.first.isAvailable, isFalse);
        expect(h.vm.entries.first.isRetired, isFalse);
        expect(h.vm.entries.last.isAvailable, isTrue);
      },
    );

    test('a read failure shows an error and a retry recovers', () async {
      final h = _Harness();
      await h.save(_bookA);
      h.flaky.failList = true;

      await h.vm.load();

      expect(h.vm.status, BookshelfStatus.error);
      expect(h.vm.failure?.code, DomainErrorCode.storageFailure);
      expect(h.vm.failure?.retryable, isTrue);

      h.flaky.failList = false;
      await h.vm.load();

      expect(h.vm.status, BookshelfStatus.ready);
      expect(h.vm.failure, isNull);
      expect(_bookIds(h.vm), [_bookA]);
    });

    test('notifies listeners while loading and when ready', () async {
      final h = _Harness();
      var count = 0;
      h.vm.addListener(() => count++);

      await h.vm.load();

      expect(count, greaterThanOrEqualTo(1));
    });

    test(
      'the last of two simultaneous loads wins without duplicates',
      () async {
        final h = _Harness();
        await h.save(_bookA);

        await Future.wait([h.vm.load(), h.vm.load()]);

        expect(_bookIds(h.vm), [_bookA]);
      },
    );
  });

  group('contains', () {
    test('is false before loading and true for a loaded book', () async {
      final h = _Harness();
      await h.save(_bookA);
      expect(h.vm.contains(_bookA), isFalse);

      await h.vm.load();

      expect(h.vm.contains(_bookA), isTrue);
      expect(h.vm.contains(_bookB), isFalse);
    });
  });

  group('save', () {
    test('saves a book, refreshes the shelf and returns the item', () async {
      final h = _Harness();
      await h.vm.load();

      final result = await h.vm.save(_bookA);

      expect(result.valueOrNull?.bookId, _bookA);
      expect(_bookIds(h.vm), [_bookA]);
      expect(h.vm.contains(_bookA), isTrue);
    });

    test('a duplicate returns a conflict and leaves the shelf alone', () async {
      final h = _Harness();
      await h.vm.load();
      await h.vm.save(_bookA);

      final result = await h.vm.save(_bookA);

      expect(result.failureOrNull?.code, DomainErrorCode.conflict);
      expect(h.vm.status, BookshelfStatus.ready);
      expect(_bookIds(h.vm), [_bookA]);
    });

    test(
      'sends the current catalog version so a stale one is rejected',
      () async {
        final h = _Harness(viewCatalog: _OtherVersionCatalog(_catalog()));
        await h.vm.load();

        final result = await h.vm.save(_bookA);

        expect(result.failureOrNull?.code, DomainErrorCode.catalogMismatch);
        expect(h.vm.entries, isEmpty);
      },
    );
  });

  group('remove', () {
    test('removes a book and refreshes the shelf', () async {
      final h = _Harness();
      await h.save(_bookA);
      await h.save(_bookB);
      await h.vm.load();

      final result = await h.vm.remove(_bookA);

      expect(result.isSuccess, isTrue);
      expect(_bookIds(h.vm), [_bookB]);
      expect(h.vm.contains(_bookA), isFalse);
    });

    test('a failed remove is returned and the shelf is unchanged', () async {
      final h = _Harness();
      await h.save(_bookA);
      await h.vm.load();
      h.flaky.failRemove = true;

      final result = await h.vm.remove(_bookA);

      expect(result.failureOrNull?.code, DomainErrorCode.storageFailure);
      expect(_bookIds(h.vm), [_bookA]);
      expect(h.vm.status, BookshelfStatus.ready);
    });

    test('an unavailable entry can still be removed', () async {
      final h = _Harness(
        viewCatalog: _catalogWith((books) {
          books.removeWhere((b) => b['id'] == _bookA);
        }),
      );
      await h.save(_bookA);
      await h.vm.load();
      expect(h.vm.entries.single.isAvailable, isFalse);

      await h.vm.remove(_bookA);

      expect(h.vm.entries, isEmpty);
    });
  });

  group('session changes', () {
    test('drops the previous user shelf and reloads', () async {
      final h = _Harness();
      await h.save(_bookA);
      await h.vm.load();
      expect(_bookIds(h.vm), [_bookA]);

      h.users.add(_userA); // 로그인: 저장소가 비워진다
      await h.vm.onSessionChanged();

      expect(h.vm.entries, isEmpty);
      expect(h.vm.status, BookshelfStatus.ready);
    });

    test('clears entries at once before the reload finishes', () async {
      final h = _Harness();
      await h.save(_bookA);
      await h.vm.load();
      final gate = Completer<void>();
      h.flaky.listGates.add(gate);

      final reload = h.vm.onSessionChanged();

      expect(h.vm.entries, isEmpty);
      expect(h.vm.status, BookshelfStatus.loading);
      gate.complete();
      await reload;
    });

    test(
      'a slow load that started before a session change is discarded',
      () async {
        final h = _Harness();
        await h.save(_bookA);
        final slow = Completer<void>();
        h.flaky.listGates.add(slow); // 첫 load만 미룬다

        final oldLoad = h.vm.load(); // 이전 사용자 시점의 데이터를 잡고 대기
        h.users.add(_userA);
        await h.vm.onSessionChanged(); // 새 사용자: 빈 책장
        expect(h.vm.entries, isEmpty);

        slow.complete();
        await oldLoad;

        expect(h.vm.entries, isEmpty);
        expect(h.vm.status, BookshelfStatus.ready);
      },
    );
  });

  group('dispose', () {
    test(
      'a load that finishes after dispose does not notify or throw',
      () async {
        final h = _Harness();
        await h.save(_bookA);
        final gate = Completer<void>();
        h.flaky.listGates.add(gate);
        var count = 0;
        h.vm.addListener(() => count++);

        final pending = h.vm.load();
        final before = count;
        h.vm.dispose();
        gate.complete();
        await pending;

        expect(count, before);
      },
    );

    test('can be disposed twice without throwing', () {
      final shelfUsers = StreamController<String?>.broadcast();
      final memory = MemoryBookshelfRepository(
        catalog: _catalog(),
        userChanges: shelfUsers.stream,
      );
      final vm = BookshelfViewModel(shelf: memory, catalog: _catalog());
      addTearDown(() {
        memory.dispose();
        shelfUsers.close();
      });

      vm.dispose();

      expect(() => vm.dispose(), returnsNormally);
    });

    test('calls after dispose do nothing', () async {
      final h = _Harness();

      h.vm.dispose();

      await h.vm.load();
      expect((await h.vm.save(_bookA)).isSuccess, isFalse);
      expect((await h.vm.remove(_bookA)).isSuccess, isFalse);
      await h.vm.onSessionChanged();
    });
  });
}
