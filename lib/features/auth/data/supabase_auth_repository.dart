import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/auth_repository.dart';
import '../domain/auth_snapshot.dart';

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  AuthSnapshot get current => _snapshot(_client.auth.currentSession);

  @override
  Stream<AuthSnapshot> get changes =>
      _client.auth.onAuthStateChange.map((event) => _snapshot(event.session));

  @override
  Future<AuthSnapshot> restore() async =>
      _snapshot(await _client.auth.getSession());

  @override
  Future<AuthSnapshot> signIn(String email, String password) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (response.session == null) {
      throw StateError('Sign-in returned no session');
    }
    return _snapshot(response.session);
  }

  @override
  Future<AuthSnapshot> signUp(String email, String password) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
    );
    if (response.user == null) throw StateError('Sign-up returned no user');
    return _snapshot(response.session);
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  AuthSnapshot _snapshot(Session? session) {
    if (session == null) return const AuthSnapshot.guest();
    final expiry = session.expiresAt;
    if (expiry == null ||
        expiry * 1000 <= DateTime.now().millisecondsSinceEpoch) {
      return const AuthSnapshot.expired();
    }
    return AuthSnapshot.authenticated(
      userId: session.user.id,
      expiresAt: DateTime.fromMillisecondsSinceEpoch(
        expiry * 1000,
        isUtc: true,
      ),
    );
  }
}
