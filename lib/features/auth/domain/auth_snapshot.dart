import '../../../shared/catalog/validators.dart';

enum AuthStatus { guest, authenticated, expired }

class AuthSnapshot {
  const AuthSnapshot.guest()
    : status = AuthStatus.guest,
      userId = null,
      expiresAt = null;

  const AuthSnapshot.expired()
    : status = AuthStatus.expired,
      userId = null,
      expiresAt = null;

  factory AuthSnapshot.authenticated({
    required String userId,
    required DateTime expiresAt,
  }) {
    if (!isCanonicalUuid(userId)) {
      throw ArgumentError.value(userId, 'userId', '정규 UUID여야 합니다');
    }
    if (!expiresAt.isUtc) {
      throw ArgumentError.value(expiresAt, 'expiresAt', 'UTC여야 합니다');
    }
    return AuthSnapshot._(AuthStatus.authenticated, userId, expiresAt);
  }

  const AuthSnapshot._(this.status, this.userId, this.expiresAt);

  final AuthStatus status;
  final String? userId;
  final DateTime? expiresAt;

  @override
  bool operator ==(Object other) =>
      other is AuthSnapshot &&
      other.status == status &&
      other.userId == userId &&
      other.expiresAt == expiresAt;

  @override
  int get hashCode => Object.hash(status, userId, expiresAt);
}
