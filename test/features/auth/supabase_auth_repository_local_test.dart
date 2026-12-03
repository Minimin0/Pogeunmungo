import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/auth/data/supabase_auth_repository.dart';
import 'package:pogeunmungo/features/auth/domain/auth_snapshot.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const localUrl = String.fromEnvironment('LOCAL_SUPABASE_URL');
const localKey = String.fromEnvironment('LOCAL_SUPABASE_KEY');

void main() {
  test(
    'local Auth signs up, restores, and signs out a synthetic user',
    () async {
      expect(localUrl, 'http://127.0.0.1:55321');
      final client = SupabaseClient(
        localUrl,
        localKey,
        authOptions: const AuthClientOptions(
          authFlowType: AuthFlowType.implicit,
        ),
      );
      final repository = SupabaseAuthRepository(client);
      final random = Random.secure();
      final nonce = List.generate(
        12,
        (_) => random.nextInt(16).toRadixString(16),
      ).join();
      final email = 'phase2a1-$nonce@example.invalid';
      try {
        expect(repository.current.status, AuthStatus.guest);
        final signedUp = await repository.signUp(email, 'Synthetic-$nonce');
        expect(signedUp.status, AuthStatus.authenticated);
        expect(signedUp.userId, isNotNull);
        expect((await repository.restore()).userId, signedUp.userId);
        await repository.signOut();
        expect(repository.current.status, AuthStatus.guest);
        final signedIn = await repository.signIn(email, 'Synthetic-$nonce');
        expect(signedIn.userId, signedUp.userId);
        await repository.signOut();
      } finally {
        await client.dispose();
      }
    },
    skip: localUrl.isEmpty || localKey.isEmpty,
  );
}
