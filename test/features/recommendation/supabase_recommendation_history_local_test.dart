import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/auth/data/supabase_auth_repository.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/features/recommendation/data/memory_recommendation_history.dart';
import 'package:pogeunmungo/features/recommendation/data/supabase_recommendation_history_repository.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_auth_repository.dart';

const localUrl = String.fromEnvironment('LOCAL_SUPABASE_URL');
const localKey = String.fromEnvironment('LOCAL_SUPABASE_KEY');

void main() {
  test(
    'local Data API enforces recommendation ownership and one response',
    () async {
      expect(Uri.parse(localUrl).host, '127.0.0.1');
      final catalog = LocalCatalogRepository(
        loader: () => File('assets/data/books.reviewed.json').readAsString(),
      );
      const authOptions = AuthClientOptions(
        authFlowType: AuthFlowType.implicit,
      );
      final first = SupabaseClient(
        localUrl,
        localKey,
        authOptions: authOptions,
      );
      final second = SupabaseClient(
        localUrl,
        localKey,
        authOptions: authOptions,
      );
      final authA = SupabaseAuthRepository(first);
      final authB = SupabaseAuthRepository(second);
      final repoA = SupabaseRecommendationHistoryRepository(
        client: first,
        auth: authA,
        catalog: catalog,
      );
      final repoB = SupabaseRecommendationHistoryRepository(
        client: second,
        auth: authB,
        catalog: catalog,
      );
      final id = newRecommendationRequestId();
      final emailSuffix = id.substring(0, 8);
      try {
        expect(
          (await repoA.list()).failureOrNull?.code,
          DomainErrorCode.unauthenticated,
        );
        await authA.signUp(
          'phase10-history-a-$emailSuffix@example.invalid',
          'Synthetic-$emailSuffix',
        );
        await authB.signUp(
          'phase10-history-b-$emailSuffix@example.invalid',
          'Synthetic-$emailSuffix',
        );
        final switchingAuth = FakeAuthRepository()..emit(authA.current);
        final delayedCatalog = _DelayedCatalog(catalog);
        final switchingRepo = SupabaseRecommendationHistoryRepository(
          client: first,
          auth: switchingAuth,
          catalog: delayedCatalog,
        );
        final pendingRead = switchingRepo.list();
        switchingAuth.emit(authB.current);
        delayedCatalog.release();
        expect(
          (await pendingRead).failureOrNull?.code,
          DomainErrorCode.forbidden,
        );
        switchingRepo.dispose();
        await switchingAuth.dispose();
        final books = (await catalog.list()).valueOrNull!;
        final book = books.first;
        final otherBook = books.firstWhere(
          (candidate) => candidate.id != book.id,
        );
        final version = (await catalog.catalogVersion()).valueOrNull!;
        expect(
          (await repoA.recordOffer(
            book: book,
            catalogVersion: version,
            requestId: id,
          )).isSuccess,
          isTrue,
        );
        expect(
          (await repoA.recordOffer(
            book: book,
            catalogVersion: version,
            requestId: id,
          )).isSuccess,
          isTrue,
        );
        expect(
          (await repoA.recordOffer(
            book: otherBook,
            catalogVersion: version,
            requestId: id,
          )).failureOrNull?.code,
          DomainErrorCode.conflict,
        );
        expect(
          (await repoA.recordOffer(
            book: book,
            catalogVersion: 'stale',
            requestId: newRecommendationRequestId(),
          )).failureOrNull?.code,
          DomainErrorCode.catalogMismatch,
        );
        expect((await repoA.list()).valueOrNull?.length, 1);
        expect((await repoB.list()).valueOrNull, isEmpty);
        expect(
          (await repoB.respond(
            id,
            RecommendationResponse.accepted,
          )).failureOrNull?.code,
          DomainErrorCode.forbidden,
        );
        expect(
          (await repoA.respond(id, RecommendationResponse.accepted)).isSuccess,
          isTrue,
        );
        expect(
          (await repoA.respond(
            id,
            RecommendationResponse.declined,
          )).failureOrNull?.code,
          DomainErrorCode.conflict,
        );
        expect(
          (await repoA.list()).valueOrNull?.single.response,
          RecommendationResponse.accepted,
        );
        final next = newRecommendationRequestId();
        expect(
          (await repoA.recordOffer(
            book: otherBook,
            catalogVersion: version,
            requestId: next,
          )).isSuccess,
          isTrue,
        );
        expect(
          (await repoA.respond(
            next,
            RecommendationResponse.declined,
          )).isSuccess,
          isTrue,
        );
        await authA.signOut();
        expect(
          (await repoA.list()).failureOrNull?.code,
          DomainErrorCode.unauthenticated,
        );
      } finally {
        repoA.dispose();
        repoB.dispose();
        await first.dispose();
        await second.dispose();
      }
    },
    skip: localUrl.isEmpty || localKey.isEmpty,
  );
}

class _DelayedCatalog implements CatalogRepository {
  _DelayedCatalog(this.base);
  final CatalogRepository base;
  final _ready = Completer<void>();

  void release() => _ready.complete();

  @override
  Future<Result<String>> catalogVersion() async {
    await _ready.future;
    return base.catalogVersion();
  }

  @override
  Future<Result<Book>> getById(String id) => base.getById(id);

  @override
  Future<Result<List<Book>>> list() => base.list();
}
