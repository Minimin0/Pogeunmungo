import 'dart:async';

import '../../../shared/catalog/validators.dart';
import '../../../shared/result/domain_failure.dart';
import '../../../shared/result/result.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/domain/auth_snapshot.dart';

class SavedConversation {
  const SavedConversation({
    required this.id,
    required this.savedAt,
    required this.messages,
  });

  final String id;
  final DateTime savedAt;
  final List<String> messages;
}

/// 합성 데이터용 세션 메모리 저장소. 서버 전송 경로는 없다.
class MemoryConversationRecords {
  MemoryConversationRecords({AuthRepository? auth})
    : _snapshot = auth?.current ?? const AuthSnapshot.guest() {
    _subscription = auth?.changes.listen((snapshot) {
      if (snapshot.status == _snapshot.status &&
          snapshot.userId == _snapshot.userId) {
        return;
      }
      _snapshot = snapshot;
      _consent = false;
      _records.clear();
      _generation++;
    });
  }

  AuthSnapshot _snapshot;
  StreamSubscription<AuthSnapshot>? _subscription;
  final _records = <SavedConversation>[];
  int _generation = 0;
  bool _consent = false;
  bool _disposed = false;

  bool get saveConversations => _consent;
  bool get isAuthenticated => _snapshot.status == AuthStatus.authenticated;

  Result<void> setConsent(bool value) {
    if (_disposed) return _failure(DomainErrorCode.forbidden);
    if (value && !isAuthenticated) {
      return _failure(DomainErrorCode.unauthenticated);
    }
    _consent = value;
    _generation++;
    return const Success(null);
  }

  Future<Result<SavedConversation>> save({
    required String id,
    required List<String> messages,
  }) async {
    if (_disposed) return _failure(DomainErrorCode.forbidden);
    if (!isAuthenticated) return _failure(DomainErrorCode.unauthenticated);
    if (!_consent) return _failure(DomainErrorCode.consentRequired);
    if (!isCanonicalUuid(id) ||
        messages.isEmpty ||
        messages.any((m) => m.trim().isEmpty)) {
      return _failure(DomainErrorCode.invalidInput);
    }
    final generation = _generation;
    await Future<void>.value();
    if (_disposed ||
        generation != _generation ||
        !isAuthenticated ||
        !_consent) {
      return _failure(DomainErrorCode.consentRequired);
    }
    if (_records.any((record) => record.id == id)) {
      return _failure(DomainErrorCode.conflict);
    }
    final record = SavedConversation(
      id: id,
      savedAt: DateTime.now().toUtc(),
      messages: List.unmodifiable(messages),
    );
    _records.insert(0, record);
    return Success(record);
  }

  Future<Result<List<SavedConversation>>> list() async {
    if (!isAuthenticated) return _failure(DomainErrorCode.unauthenticated);
    final generation = _generation;
    await Future<void>.value();
    if (_disposed || generation != _generation) {
      return _failure(DomainErrorCode.forbidden);
    }
    return Success(List.unmodifiable(_records));
  }

  Future<Result<void>> delete(String id) async {
    if (!isAuthenticated) return _failure(DomainErrorCode.unauthenticated);
    if (_disposed) return _failure(DomainErrorCode.forbidden);
    _records.removeWhere((record) => record.id == id);
    return const Success(null);
  }

  Future<Result<void>> deleteAll() async {
    if (!isAuthenticated) return _failure(DomainErrorCode.unauthenticated);
    if (_disposed) return _failure(DomainErrorCode.forbidden);
    _records.clear();
    return const Success(null);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _records.clear();
    _subscription?.cancel();
  }

  Failure<T> _failure<T>(DomainErrorCode code) =>
      Failure(DomainFailure.of(code));
}
