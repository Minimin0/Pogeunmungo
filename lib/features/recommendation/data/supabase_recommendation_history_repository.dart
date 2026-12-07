import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/validators.dart';
import '../../../shared/result/domain_failure.dart';
import '../../../shared/result/result.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/domain/auth_snapshot.dart';
import '../../catalog/domain/catalog_repository.dart';
import 'memory_recommendation_history.dart';

/// Local-stack product adapter. AppServices keeps guest and production history
/// in memory until the privacy release gate explicitly enables persistence.
class SupabaseRecommendationHistoryRepository implements RecommendationHistory {
  SupabaseRecommendationHistoryRepository({
    required this._client,
    required this._auth,
    required this.catalog,
  }) {
    _subscription = _auth.changes.listen((_) => _generation++);
  }

  final SupabaseClient _client;
  final AuthRepository _auth;
  final CatalogRepository catalog;
  late final StreamSubscription<AuthSnapshot> _subscription;
  int _generation = 0;
  bool _disposed = false;

  @override
  bool get isPersistent => true;

  String? _user() {
    final snapshot = _auth.current;
    final session = _client.auth.currentSession;
    final now = DateTime.now().toUtc();
    if (_disposed ||
        snapshot.status != AuthStatus.authenticated ||
        snapshot.userId == null ||
        snapshot.expiresAt == null ||
        !snapshot.expiresAt!.isAfter(now) ||
        session == null ||
        session.user.id != snapshot.userId ||
        session.expiresAt == null ||
        session.expiresAt! * 1000 <= now.millisecondsSinceEpoch) {
      return null;
    }
    return snapshot.userId;
  }

  bool _sameUser(String user, int generation) =>
      generation == _generation && _user() == user;

  @override
  Future<Result<void>> recordOffer({
    required Book book,
    required String catalogVersion,
    required String requestId,
  }) async {
    if (!isCanonicalUuid(requestId)) return _fail(DomainErrorCode.invalidInput);
    final user = _user();
    if (user == null) return _fail(DomainErrorCode.unauthenticated);
    final generation = _generation;
    final version = await catalog.catalogVersion();
    final found = await catalog.getById(book.id);
    if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
    if (version.valueOrNull != catalogVersion ||
        book.catalogVersion != catalogVersion ||
        found.valueOrNull?.isRecommendable != true ||
        found.valueOrNull?.catalogVersion != catalogVersion) {
      return _fail(DomainErrorCode.catalogMismatch);
    }
    try {
      await _client.from('recommendation_history').insert({
        'user_id': user,
        'book_id': book.id,
        'catalog_version': catalogVersion,
        'request_id': requestId,
      });
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      return const Success(null);
    } on PostgrestException catch (error) {
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      if (error.code == '23505') {
        try {
          final existing = await _client
              .from('recommendation_history')
              .select('book_id,catalog_version')
              .eq('user_id', user)
              .eq('request_id', requestId)
              .maybeSingle();
          if (!_sameUser(user, generation)) {
            return _fail(DomainErrorCode.forbidden);
          }
          if (existing?['book_id'] == book.id &&
              existing?['catalog_version'] == catalogVersion) {
            return const Success(null);
          }
          return _fail(DomainErrorCode.conflict);
        } catch (lookupError) {
          if (!_sameUser(user, generation)) {
            return _fail(DomainErrorCode.forbidden);
          }
          return _error(lookupError);
        }
      }
      return _error(error, offer: true);
    } catch (error) {
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      return _error(error);
    }
  }

  @override
  Future<Result<List<RecommendationHistoryItem>>> list() async {
    final user = _user();
    if (user == null) return _fail(DomainErrorCode.unauthenticated);
    final generation = _generation;
    final version = await catalog.catalogVersion();
    if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
    if (version.valueOrNull == null) return Failure(version.failureOrNull!);
    try {
      final rows = await _client
          .from('recommendation_history')
          .select('request_id,book_id,catalog_version,recommended_at,response')
          .eq('user_id', user)
          .order('recommended_at', ascending: false);
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      final visible = <RecommendationHistoryItem>[];
      for (final row in rows) {
        if (row['catalog_version'] != version.valueOrNull) continue;
        final found = await catalog.getById(row['book_id'] as String);
        if (!_sameUser(user, generation)) {
          return _fail(DomainErrorCode.forbidden);
        }
        final book = found.valueOrNull;
        if (book == null ||
            !book.isRecommendable ||
            book.catalogVersion != version.valueOrNull) {
          continue;
        }
        visible.add(
          RecommendationHistoryItem(
            id: row['request_id'] as String,
            bookId: book.id,
            catalogVersion: version.valueOrNull!,
            recommendedAt: DateTime.parse(row['recommended_at'] as String)
                .toUtc(),
            response: switch (row['response']) {
              'accepted' => RecommendationResponse.accepted,
              'declined' => RecommendationResponse.declined,
              _ => null,
            },
            book: book,
          ),
        );
      }
      return Success(List.unmodifiable(visible));
    } catch (error) {
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      return _error(error);
    }
  }

  @override
  Future<Result<void>> respond(
    String requestId,
    RecommendationResponse response,
  ) async {
    if (!isCanonicalUuid(requestId)) return _fail(DomainErrorCode.invalidInput);
    final user = _user();
    if (user == null) return _fail(DomainErrorCode.unauthenticated);
    final generation = _generation;
    final version = await catalog.catalogVersion();
    if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
    if (version.valueOrNull == null) return Failure(version.failureOrNull!);
    try {
      final offer = await _client
          .from('recommendation_history')
          .select('catalog_version,response')
          .eq('user_id', user)
          .eq('request_id', requestId)
          .maybeSingle();
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      if (offer == null) return _fail(DomainErrorCode.forbidden);
      if (offer['catalog_version'] != version.valueOrNull) {
        return _fail(DomainErrorCode.catalogMismatch);
      }
      if (offer['response'] != null) return _fail(DomainErrorCode.conflict);
      final rows = await _client
          .from('recommendation_history')
          .update({'response': response.name})
          .eq('user_id', user)
          .eq('request_id', requestId)
          .isFilter('response', null)
          .select('request_id');
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      return rows.length == 1
          ? const Success(null)
          : _fail(DomainErrorCode.conflict);
    } catch (error) {
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      return _error(error, response: true);
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _generation++;
    _subscription.cancel();
  }

  Failure<T> _fail<T>(DomainErrorCode code) => Failure(DomainFailure.of(code));

  Failure<T> _error<T>(
    Object error, {
    bool offer = false,
    bool response = false,
  }) {
    if (error is SocketException || error is TimeoutException) {
      return _fail(DomainErrorCode.networkUnavailable);
    }
    if (error is PostgrestException) {
      return _fail(switch (error.code) {
        '42501' || 'PGRST301' => DomainErrorCode.forbidden,
        '23505' => DomainErrorCode.conflict,
        '23514' when offer => DomainErrorCode.catalogMismatch,
        '23514' when response => DomainErrorCode.conflict,
        _ => DomainErrorCode.storageFailure,
      });
    }
    if (error is FormatException || error is TypeError) {
      return _fail(DomainErrorCode.storageFailure);
    }
    return _fail(DomainErrorCode.networkUnavailable);
  }
}

/// Selects server storage only for an authenticated user in the local QA app.
class SessionRecommendationHistory implements RecommendationHistory {
  SessionRecommendationHistory({
    required this.auth,
    required this.memory,
    required this.server,
  });

  final AuthRepository auth;
  final MemoryRecommendationHistory memory;
  final SupabaseRecommendationHistoryRepository server;

  RecommendationHistory? get _current => switch (auth.current.status) {
    AuthStatus.guest => memory,
    AuthStatus.authenticated => server,
    AuthStatus.expired => null,
  };

  @override
  bool get isPersistent => _current == server;

  @override
  Future<Result<void>> recordOffer({
    required Book book,
    required String catalogVersion,
    required String requestId,
  }) =>
      _current?.recordOffer(
        book: book,
        catalogVersion: catalogVersion,
        requestId: requestId,
      ) ??
      Future.value(Failure(DomainFailure.of(DomainErrorCode.unauthenticated)));

  @override
  Future<Result<List<RecommendationHistoryItem>>> list() =>
      _current?.list() ??
      Future.value(Failure(DomainFailure.of(DomainErrorCode.unauthenticated)));

  @override
  Future<Result<void>> respond(String id, RecommendationResponse response) =>
      _current?.respond(id, response) ??
      Future.value(Failure(DomainFailure.of(DomainErrorCode.unauthenticated)));

  @override
  void dispose() {
    memory.dispose();
    server.dispose();
  }
}
