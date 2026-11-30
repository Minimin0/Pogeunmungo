import 'dart:async';

import 'auth_snapshot.dart';

abstract interface class AuthRepository {
  AuthSnapshot get current;
  Stream<AuthSnapshot> get changes;

  Future<AuthSnapshot> restore();
  Future<AuthSnapshot> signIn(String email, String password);
  Future<AuthSnapshot> signUp(String email, String password);
  Future<void> signOut();
}
