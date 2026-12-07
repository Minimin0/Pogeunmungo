import 'dart:async';
import 'dart:math';

import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/validators.dart';
import '../../../shared/result/domain_failure.dart';
import '../../../shared/result/result.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/domain/auth_snapshot.dart';
import '../../catalog/domain/catalog_repository.dart';

enum RecommendationResponse { accepted, declined }

String newRecommendationRequestId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class RecommendationHistoryItem {
  const RecommendationHistoryItem({
    required this.id,
    required this.bookId,
    required this.catalogVersion,
    required this.recommendedAt,
    required this.response,
    required this.book,
  });

  final String id;
  final String bookId;
  final String catalogVersion;
  final DateTime recommendedAt;
  final RecommendationResponse? response;
  final Book book;
}

abstract interface class RecommendationHistory {
  bool get isPersistent;
  Future<Result<void>> recordOffer({
    required Book book,
    required String catalogVersion,
    required String requestId,
  });
  Future<Result<List<RecommendationHistoryItem>>> list();
  Future<Result<void>> respond(String id, RecommendationResponse response);
  void dispose();
}

/// 현재 앱 세션의 추천 제안만 보관한다. 대화·감정 원문·추천 이유는 저장하지 않는다.
class MemoryRecommendationHistory implements RecommendationHistory {
  MemoryRecommendationHistory({required this.catalog, AuthRepository? auth})
    : _userId = auth?.current.userId {
    _subscription = auth?.changes.listen((snapshot) {
      if (snapshot.userId == _userId) return;
      _userId = snapshot.userId;
      _items.clear();
      _generation++;
    });
  }

  final CatalogRepository catalog;
  StreamSubscription<AuthSnapshot>? _subscription;
  String? _userId;
  final _items = <_Offer>[];
  int _generation = 0;
  bool _disposed = false;

  @override
  bool get isPersistent => false;

  @override
  Future<Result<void>> recordOffer({
    required Book book,
    required String catalogVersion,
    required String requestId,
  }) async {
    if (_disposed || !isCanonicalUuid(requestId)) {
      return _failure(DomainErrorCode.invalidInput);
    }
    final generation = _generation;
    final current = await catalog.catalogVersion();
    final found = await catalog.getById(book.id);
    if (generation != _generation || _disposed) {
      return _failure(DomainErrorCode.forbidden);
    }
    if (current.valueOrNull != catalogVersion ||
        book.catalogVersion != catalogVersion ||
        found.valueOrNull?.isRecommendable != true) {
      return _failure(DomainErrorCode.catalogMismatch);
    }
    if (_items.any((item) => item.id == requestId)) return const Success(null);
    _items.insert(
      0,
      _Offer(requestId, book.id, catalogVersion, DateTime.now().toUtc()),
    );
    return const Success(null);
  }

  @override
  Future<Result<List<RecommendationHistoryItem>>> list() async {
    if (_disposed) return _failure(DomainErrorCode.forbidden);
    final generation = _generation;
    final current = await catalog.catalogVersion();
    if (generation != _generation || _disposed) {
      return _failure(DomainErrorCode.forbidden);
    }
    if (current.valueOrNull == null) return Failure(current.failureOrNull!);
    final visible = <RecommendationHistoryItem>[];
    for (final item in List<_Offer>.of(_items)) {
      if (item.catalogVersion != current.valueOrNull) continue;
      final found = await catalog.getById(item.bookId);
      if (generation != _generation || _disposed) {
        return _failure(DomainErrorCode.forbidden);
      }
      final book = found.valueOrNull;
      if (book == null ||
          !book.isRecommendable ||
          book.catalogVersion != item.catalogVersion) {
        continue;
      }
      visible.add(
        RecommendationHistoryItem(
          id: item.id,
          bookId: item.bookId,
          catalogVersion: item.catalogVersion,
          recommendedAt: item.at,
          response: item.response,
          book: book,
        ),
      );
    }
    return Success(List.unmodifiable(visible));
  }

  @override
  Future<Result<void>> respond(
    String id,
    RecommendationResponse response,
  ) async {
    if (_disposed) return _failure(DomainErrorCode.forbidden);
    final generation = _generation;
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return _failure(DomainErrorCode.invalidInput);
    final current = await catalog.catalogVersion();
    if (_disposed || generation != _generation) {
      return _failure(DomainErrorCode.forbidden);
    }
    if (current.valueOrNull != _items[index].catalogVersion) {
      return _failure(DomainErrorCode.catalogMismatch);
    }
    if (_items[index].response != null) {
      return _failure(DomainErrorCode.conflict);
    }
    _items[index] = _items[index].withResponse(response);
    return const Success(null);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _items.clear();
    _subscription?.cancel();
  }

  Failure<T> _failure<T>(DomainErrorCode code) =>
      Failure(DomainFailure.of(code));
}

class _Offer {
  const _Offer(
    this.id,
    this.bookId,
    this.catalogVersion,
    this.at, [
    this.response,
  ]);
  final String id;
  final String bookId;
  final String catalogVersion;
  final DateTime at;
  final RecommendationResponse? response;
  _Offer withResponse(RecommendationResponse value) =>
      _Offer(id, bookId, catalogVersion, at, value);
}
