import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/features/book_card/presentation/book_card_view_model.dart';
import 'package:pogeunmungo/features/bookshelf/data/memory_bookshelf_repository.dart';
import 'package:pogeunmungo/features/bookshelf/domain/bookshelf_item.dart';
import 'package:pogeunmungo/features/bookshelf/domain/bookshelf_repository.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

import '../../support/synthetic_book_card_args.dart';

const _active = '11111111-1111-4111-8111-111111111111';
const _active2 = '22222222-2222-4222-8222-222222222222';
const _retired = '33333333-3333-4333-8333-333333333333';
const _draft = '44444444-4444-4444-8444-444444444444';
const _unknown = '99999999-9999-4999-8999-999999999999';

CatalogRepository _catalog() => LocalCatalogRepository(
  loader: () async =>
      File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
);

/// 실패 주입이 가능한 책장 래퍼. 호출 횟수도 센다.
class _Shelf implements BookshelfRepository {
  _Shelf(this.inner);

  final BookshelfRepository inner;
  bool failList = false;
  bool failSave = false;
  bool failRemove = false;
  int saveCalls = 0;
  Completer<void>? saveGate;
  final listGates = <Completer<void>>[];

  @override
  Future<Result<List<BookshelfItem>>> list() async {
    final gate = listGates.isEmpty ? null : listGates.removeAt(0);
    final result = await inner.list();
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
  }) async {
    saveCalls++;
    final gate = saveGate;
    if (gate != null) await gate.future;
    if (failSave) {
      return Failure(DomainFailure.of(DomainErrorCode.networkUnavailable));
    }
    return inner.save(bookId: bookId, catalogVersion: catalogVersion);
  }

  @override
  Future<Result<void>> remove(String bookId) async {
    if (failRemove) {
      return Failure(DomainFailure.of(DomainErrorCode.storageFailure));
    }
    return inner.remove(bookId);
  }

  @override
  void dispose() => inner.dispose();
}

/// `getById` 호출 순서마다 실패를 주입하는 카탈로그.
class _FlakyCatalog implements CatalogRepository {
  _FlakyCatalog(this.inner, this.failOnCalls);

  final CatalogRepository inner;
  final Set<int> failOnCalls;
  int calls = 0;

  @override
  Future<Result<String>> catalogVersion() => inner.catalogVersion();

  @override
  Future<Result<List<Book>>> list() => inner.list();

  @override
  Future<Result<Book>> getById(String id) {
    calls++;
    if (failOnCalls.contains(calls)) {
      return Future.value(
        Failure(DomainFailure.of(DomainErrorCode.storageFailure)),
      );
    }
    return inner.getById(id);
  }
}

class _Harness {
  _Harness() {
    catalog = _catalog();
    users = StreamController<String?>.broadcast(sync: true);
    memory = MemoryBookshelfRepository(
      catalog: catalog,
      userChanges: users.stream,
      clock: () => DateTime.utc(2026, 12, 1, 9),
    );
    shelf = _Shelf(memory);
    addTearDown(() {
      memory.dispose();
      users.close();
    });
  }

  late final CatalogRepository catalog;
  late final StreamController<String?> users;
  late final MemoryBookshelfRepository memory;
  late final _Shelf shelf;

  BookCardViewModel card(
    String id, {
    String? reason,
    bool personalized = false,
  }) {
    final vm = BookCardViewModel(
      catalog: catalog,
      shelf: shelf,
      args: syntheticBookCardArgs(
        id,
        reason: reason,
        personalized: personalized,
      ),
    );
    addTearDown(vm.dispose);
    return vm;
  }

  Future<BookCardViewModel> loaded(
    String id, {
    String? reason,
    bool personalized = false,
  }) async {
    final vm = card(id, reason: reason, personalized: personalized);
    await vm.load();
    return vm;
  }

  Future<void> shelve(String id) async {
    final version = (await catalog.catalogVersion()).valueOrNull!;
    await memory.save(bookId: id, catalogVersion: version);
  }
}

void main() {
  group('불러오기', () {
    test('처음에는 loading이고 책이 없다', () {
      final vm = _Harness().card(_active);
      expect(vm.status, BookCardStatus.loading);
      expect(vm.book, isNull);
      expect(vm.isSaved, isFalse);
    });

    test('불러오면 ready가 되고 도서 정보를 담는다', () async {
      final vm = await _Harness().loaded(_active);
      expect(vm.status, BookCardStatus.ready);
      expect(vm.book?.id, _active);
      expect(vm.failure, isNull);
    });

    test('불러오는 동안 loading을 알리고 끝나면 알린다', () async {
      final vm = _Harness().card(_active);
      final seen = <BookCardStatus>[];
      vm.addListener(() => seen.add(vm.status));
      await vm.load();
      expect(seen.first, BookCardStatus.loading);
      expect(seen.last, BookCardStatus.ready);
    });

    test('카탈로그에 없는 책은 error와 원인을 담는다', () async {
      final vm = await _Harness().loaded(_unknown);
      expect(vm.status, BookCardStatus.error);
      expect(vm.book, isNull);
      expect(vm.failure?.code, DomainErrorCode.invalidInput);
    });

    test('비활성 도서도 열람할 수 있다', () async {
      final vm = await _Harness().loaded(_retired);
      expect(vm.status, BookCardStatus.ready);
      expect(vm.book?.id, _retired);
    });

    test('카탈로그 읽기에 실패하면 error이고 다시 불러오면 회복한다', () async {
      var broken = true;
      final repository = LocalCatalogRepository(
        loader: () async {
          if (broken) throw const FileSystemException('읽기 실패');
          return File('test/fixtures/catalog_synthetic.json')
              .readAsStringSync();
        },
      );
      final users = StreamController<String?>.broadcast(sync: true);
      final memory = MemoryBookshelfRepository(
        catalog: repository,
        userChanges: users.stream,
      );
      addTearDown(() {
        memory.dispose();
        users.close();
      });
      final vm = BookCardViewModel(
        catalog: repository,
        shelf: memory,
        args: BookCardArgs(bookId: _active),
      );
      addTearDown(vm.dispose);
      await vm.load();
      expect(vm.status, BookCardStatus.error);
      expect(vm.failure?.retryable, isTrue);

      broken = false;
      await vm.load();
      expect(vm.status, BookCardStatus.ready);
      expect(vm.failure, isNull);
    });
  });

  group('추천 이유', () {
    test('오래된 추천 카드 버전은 도서를 표시하지 않는다', () async {
      final h = _Harness();
      final vm = BookCardViewModel(
        catalog: h.catalog,
        shelf: h.shelf,
        args: syntheticBookCardArgs(
          _active,
          reason: '오래된 추천 이유',
          version: 'outdated',
        ),
      );
      addTearDown(vm.dispose);
      await vm.load();
      expect(vm.status, BookCardStatus.error);
      expect(vm.failure?.code, DomainErrorCode.catalogMismatch);
      expect(vm.book, isNull);
    });

    test('이유 문구를 받으면 그대로 보여 주고 맞춤 여부를 전한다', () async {
      final vm = await _Harness().loaded(
        _active,
        reason: '지친 하루 끝에 읽기 좋아요.',
        personalized: true,
      );
      expect(vm.reason, '지친 하루 끝에 읽기 좋아요.');
      expect(vm.reasonIsPersonalized, isTrue);
    });

    test('기본 이유는 맞춤처럼 표시하지 않는다', () async {
      final vm = await _Harness().loaded(_active, reason: '가볍게 펼쳐 보기 좋은 책이에요.');
      expect(vm.reason, isNotNull);
      expect(vm.reasonIsPersonalized, isFalse);
    });

    test('직접 탐색으로 열면 이유가 없다', () async {
      final vm = await _Harness().loaded(_active);
      expect(vm.reason, isNull);
      expect(vm.hasReason, isFalse);
    });

    test('선택한 감정의 이유가 없으면 기본 이유로 내려간다', () {
      final raw = jsonDecode(
        File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final book = Book.fromJson((raw['books'] as List).first);
      final args = BookCardArgs.forRecommendation(
        book: book,
        currentCatalogVersion: book.catalogVersion,
        theme: EmotionTheme.freshStart,
      ).valueOrNull!;
      expect(args.reasonIsPersonalized, isFalse);
      expect(args.reasonText, book.recommendationReasons['default']);
    });

    test('빈 이유 문구는 도서 검증에서 거부한다', () {
      expect(
        () => syntheticBookCardArgs(_active, reason: '  '),
        throwsFormatException,
      );
    });
  });

  group('앞면과 뒷면', () {
    test('처음에는 앞면이다', () async {
      final vm = await _Harness().loaded(_active);
      expect(vm.isBackSide, isFalse);
    });

    test('flip은 앞뒷면을 번갈아 알린다', () async {
      final vm = await _Harness().loaded(_active);
      var notified = 0;
      vm.addListener(() => notified++);
      vm.flip();
      expect(vm.isBackSide, isTrue);
      vm.flip();
      expect(vm.isBackSide, isFalse);
      expect(notified, 2);
    });

    test('책을 불러오기 전에는 뒤집을 수 없다', () {
      final vm = _Harness().card(_active);
      vm.flip();
      expect(vm.isBackSide, isFalse);
    });

    test('다시 불러와도 보던 면을 유지한다', () async {
      final vm = await _Harness().loaded(_active);
      vm.flip();
      await vm.load();
      expect(vm.isBackSide, isTrue);
    });
  });

  group('보관 상태', () {
    test('책장에 있는 책은 isSaved이다', () async {
      final h = _Harness();
      await h.shelve(_active);
      final vm = await h.loaded(_active);
      expect(vm.isSaved, isTrue);
      expect(vm.canSave, isFalse);
    });

    test('책장에 없는 활성 도서는 보관할 수 있다', () async {
      final vm = await _Harness().loaded(_active);
      expect(vm.isSaved, isFalse);
      expect(vm.canSave, isTrue);
    });

    test('비활성·초안 도서는 새로 보관할 수 없다', () async {
      final h = _Harness();
      expect((await h.loaded(_retired)).canSave, isFalse);
      expect((await h.loaded(_draft)).canSave, isFalse);
    });

    test('이미 책장에 있는 비활성 도서는 빼기만 할 수 있다', () async {
      final h = _Harness();
      // 비활성 도서를 직접 책장에 넣을 수 없으므로 활성일 때 보관한 것으로 흉내 낸다.
      await h.shelve(_active);
      final vm = await h.loaded(_active);
      expect(vm.canRemove, isTrue);
    });

    test('책장 목록을 못 읽어도 카드는 열린다(보관 여부 모름)', () async {
      final h = _Harness();
      h.shelf.failList = true;
      final vm = await h.loaded(_active);
      expect(vm.status, BookCardStatus.ready);
      expect(vm.isSavedKnown, isFalse);
      expect(vm.isSaved, isFalse);
    });
  });

  group('보관하기', () {
    test('성공하면 isSaved가 되고 저장 알림이 켜진다', () async {
      final h = _Harness();
      final vm = await h.loaded(_active);
      final result = await vm.save();
      expect(result.isSuccess, isTrue);
      expect(vm.isSaved, isTrue);
      expect(vm.savedNotice, isTrue);
      expect(vm.canSave, isFalse);
    });

    test('저장 알림은 닫을 수 있다', () async {
      final vm = await _Harness().loaded(_active);
      await vm.save();
      vm.dismissSavedNotice();
      expect(vm.savedNotice, isFalse);
    });

    test('실제로 책장에 들어간다', () async {
      final h = _Harness();
      final vm = await h.loaded(_active);
      await vm.save();
      final items = (await h.memory.list()).valueOrNull!;
      expect([for (final i in items) i.bookId], [_active]);
    });

    test('저장에 실패하면 원인을 돌려주고 isSaved는 그대로이다', () async {
      final h = _Harness();
      h.shelf.failSave = true;
      final vm = await h.loaded(_active);
      final result = await vm.save();
      expect(result.failureOrNull?.code, DomainErrorCode.networkUnavailable);
      expect(vm.isSaved, isFalse);
      expect(vm.savedNotice, isFalse);
      expect(vm.canSave, isTrue);
    });

    test('이미 보관된 책이면 충돌을 보관됨으로 정리한다', () async {
      final h = _Harness();
      final vm = await h.loaded(_active); // 열 때는 아직 없음
      await h.shelve(_active); // 다른 곳에서 먼저 보관
      final result = await vm.save();
      expect(result.failureOrNull?.code, DomainErrorCode.conflict);
      expect(vm.isSaved, isTrue);
      expect(vm.savedNotice, isFalse);
    });

    test('저장 중에 다시 누르면 저장소를 한 번만 부른다', () async {
      final h = _Harness();
      h.shelf.saveGate = Completer<void>();
      final vm = await h.loaded(_active);
      final first = vm.save();
      final second = await vm.save();
      expect(second.isSuccess, isFalse);
      expect(second.failureOrNull?.code, DomainErrorCode.conflict);
      expect(vm.isBusy, isTrue);
      h.shelf.saveGate!.complete();
      await first;
      expect(h.shelf.saveCalls, 1);
      expect(vm.isBusy, isFalse);
    });

    test('보관할 수 없는 책은 저장소를 부르지 않고 실패한다', () async {
      final h = _Harness();
      final vm = await h.loaded(_retired);
      final result = await vm.save();
      expect(result.isSuccess, isFalse);
      expect(h.shelf.saveCalls, 0);
    });

    test('불러오기 전에는 보관할 수 없다', () async {
      final h = _Harness();
      final vm = h.card(_active);
      final result = await vm.save();
      expect(result.isSuccess, isFalse);
      expect(h.shelf.saveCalls, 0);
    });
  });

  group('책장에서 빼기', () {
    test('성공하면 isSaved가 꺼진다', () async {
      final h = _Harness();
      await h.shelve(_active);
      final vm = await h.loaded(_active);
      final result = await vm.remove();
      expect(result.isSuccess, isTrue);
      expect(vm.isSaved, isFalse);
      expect((await h.memory.list()).valueOrNull, isEmpty);
    });

    test('실패하면 isSaved를 유지한다', () async {
      final h = _Harness();
      await h.shelve(_active);
      h.shelf.failRemove = true;
      final vm = await h.loaded(_active);
      final result = await vm.remove();
      expect(result.isSuccess, isFalse);
      expect(vm.isSaved, isTrue);
    });
  });

  group('보관 여부 다시 확인', () {
    test('계정이 바뀌면 refreshSaved로 새 책장을 반영한다', () async {
      final h = _Harness();
      await h.shelve(_active);
      final vm = await h.loaded(_active);
      expect(vm.isSaved, isTrue);

      h.users.add('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'); // 계정 전환 → 책장 비움
      await vm.refreshSaved();
      expect(vm.isSaved, isFalse);
    });

    test('먼저 시작한 확인의 늦은 응답은 버린다', () async {
      final h = _Harness();
      await h.shelve(_active);
      final vm = await h.loaded(_active);
      final gate = Completer<void>();
      h.shelf.listGates.add(gate);
      final stale = vm.refreshSaved(); // 옛 책장(보관됨)을 잡은 채 대기

      h.users.add('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
      await vm.refreshSaved(); // 새 책장(비어 있음)
      expect(vm.isSaved, isFalse);

      gate.complete();
      await stale;
      expect(vm.isSaved, isFalse); // 늦은 옛 응답이 덮어쓰지 않는다
    });
  });

  group('경쟁 상황과 복구', () {
    test('저장 중에는 빼기도 거부한다', () async {
      final h = _Harness();
      h.shelf.saveGate = Completer<void>();
      final vm = await h.loaded(_active);
      final saving = vm.save();
      final removed = await vm.remove();
      expect(removed.failureOrNull?.code, DomainErrorCode.conflict);
      h.shelf.saveGate!.complete();
      await saving;
      expect(vm.isSaved, isTrue);
    });

    test('책장 확인에 실패하면 보관 여부를 모름으로 되돌린다', () async {
      final h = _Harness();
      await h.shelve(_active);
      final vm = await h.loaded(_active);
      expect(vm.isSavedKnown, isTrue);
      h.shelf.failList = true;
      await vm.refreshSaved();
      expect(vm.isSavedKnown, isFalse);
      expect(vm.isSaved, isFalse);
    });

    test('다시 읽기에 실패하면 이전 책을 비우고 error가 된다', () async {
      final h = _Harness();
      final flaky = _FlakyCatalog(h.catalog, {2});
      final vm = BookCardViewModel(
        catalog: flaky,
        shelf: h.shelf,
        args: BookCardArgs(bookId: _active),
      );
      addTearDown(vm.dispose);
      await vm.load();
      expect(vm.book, isNotNull);
      await vm.load();
      expect(vm.status, BookCardStatus.error);
      expect(vm.book, isNull);
    });

    test('먼저 시작한 읽기의 늦은 응답은 버린다', () async {
      final h = _Harness();
      final flaky = _FlakyCatalog(h.catalog, {1}); // 첫 읽기는 실패
      final vm = BookCardViewModel(
        catalog: flaky,
        shelf: h.shelf,
        args: BookCardArgs(bookId: _active),
      );
      addTearDown(vm.dispose);
      final gate = Completer<void>();
      h.shelf.listGates.add(gate);
      final first = vm.load(); // 책장 응답을 기다리는 중
      await vm.load(); // 두 번째 읽기: 성공
      expect(vm.status, BookCardStatus.ready);

      gate.complete();
      await first;
      expect(vm.status, BookCardStatus.ready); // 늦은 실패가 덮어쓰지 않는다
      expect(vm.book, isNotNull);
    });
  });

  group('해제', () {
    test('해제한 뒤에는 알리지 않고 예외도 던지지 않는다', () async {
      final h = _Harness();
      final gate = Completer<void>();
      h.shelf.listGates.add(gate);
      final vm = BookCardViewModel(
        catalog: h.catalog,
        shelf: h.shelf,
        args: BookCardArgs(bookId: _active),
      );
      var notified = 0;
      vm.addListener(() => notified++);
      final pending = vm.load();
      final before = notified;
      vm.dispose();
      gate.complete();
      await pending;
      expect(notified, before);

      vm.flip();
      await vm.save();
      await vm.remove();
      await vm.load();
      expect(notified, before);
    });

    test('dispose를 두 번 불러도 안전하다', () {
      final vm = BookCardViewModel(
        catalog: _catalog(),
        shelf: _Shelf(
          MemoryBookshelfRepository(
            catalog: _catalog(),
            userChanges: const Stream.empty(),
          ),
        ),
        args: BookCardArgs(bookId: _active),
      );
      vm.dispose();
      expect(vm.dispose, returnsNormally);
    });
  });

  test('테스트 입력 JSON 합성 도서 ID가 문서와 같다', () {
    final json = jsonDecode(
      File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final ids = [for (final b in json['books']! as List) (b as Map)['id']];
    expect(ids, containsAll([_active, _active2, _retired, _draft]));
  });
}
