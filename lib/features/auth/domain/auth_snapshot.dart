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

  const AuthSnapshot.authenticated({
    required String this.userId,
    required DateTime this.expiresAt,
  }) : status = AuthStatus.authenticated;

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
