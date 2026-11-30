import 'dart:async';

import 'package:pogeunmungo/features/auth/domain/auth_repository.dart';
import 'package:pogeunmungo/features/auth/domain/auth_snapshot.dart';

class FakeAuthRepository implements AuthRepository {
  final _changes = StreamController<AuthSnapshot>.broadcast();
  final accounts = <String, String>{};
  AuthSnapshot _current = const AuthSnapshot.guest();
  bool confirmEmail = false;
  bool failNext = false;
  int signInCalls = 0;

  @override
  AuthSnapshot get current => _current;

  @override
  Stream<AuthSnapshot> get changes => _changes.stream;

  @override
  Future<AuthSnapshot> restore() async => _current;

  @override
  Future<AuthSnapshot> signIn(String email, String password) async {
    signInCalls++;
    if (failNext || !accounts.containsKey(email)) {
      failNext = false;
      throw StateError('Synthetic auth failure');
    }
    return _emit(
      AuthSnapshot.authenticated(
        userId: accounts[email]!,
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
  }

  @override
  Future<AuthSnapshot> signUp(String email, String password) async {
    if (failNext) {
      failNext = false;
      throw StateError('Synthetic auth failure');
    }
    accounts[email] =
        '00000000-0000-0000-0000-${(accounts.length + 1).toString().padLeft(12, '0')}';
    if (confirmEmail) return _current;
    return signIn(email, password);
  }

  @override
  Future<void> signOut() async {
    _emit(const AuthSnapshot.guest());
  }

  AuthSnapshot emit(AuthSnapshot next) => _emit(next);

  AuthSnapshot _emit(AuthSnapshot next) {
    _current = next;
    _changes.add(next);
    return next;
  }

  Future<void> dispose() => _changes.close();
}
