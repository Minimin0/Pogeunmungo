import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/auth/data/supabase_auth_repository.dart';
import 'package:pogeunmungo/features/auth/domain/auth_snapshot.dart';
import 'package:pogeunmungo/features/librarian/domain/conversation_message.dart';
import 'package:pogeunmungo/features/settings/data/supabase_private_data_repository.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const localUrl = String.fromEnvironment('LOCAL_SUPABASE_URL');
const localKey = String.fromEnvironment('LOCAL_SUPABASE_KEY');

void main() {
  test('two sessions revoke consent before plaintext RPC', () async {
    expect(Uri.parse(localUrl).host, '127.0.0.1');
    final nonce = Random.secure().nextInt(1 << 30).toRadixString(16);
    final email = 'domaina07-$nonce@example.invalid';
    final password = 'Synthetic-$nonce';
    const options = AuthClientOptions(authFlowType: AuthFlowType.implicit);
    final first = SupabaseClient(localUrl, localKey, authOptions: options);
    final second = SupabaseClient(localUrl, localKey, authOptions: options);
    final firstAuth = SupabaseAuthRepository(first);
    final secondAuth = SupabaseAuthRepository(second);
    final firstRepo = SupabasePrivateDataRepository(first, firstAuth);
    final secondRepo = SupabasePrivateDataRepository(second, secondAuth);
    try {
      expect(
        (await firstAuth.signUp(email, password)).status,
        AuthStatus.authenticated,
      );
      expect(
        (await secondAuth.signIn(email, password)).status,
        AuthStatus.authenticated,
      );
      expect((await firstRepo.loadPreferences()).isSuccess, isTrue);
      expect((await secondRepo.loadPreferences()).isSuccess, isTrue);
      expect((await secondRepo.setConsent(true)).isSuccess, isTrue);
      await _until(() => firstRepo.consentConfirmed);
      final racedSave = firstRepo.saveConversation(
        requestId: '00000000-0000-4000-8000-000000000006',
        messages: const [
          ConversationMessage(role: 'user', content: 'synthetic-race-07'),
        ],
      );
      final racedRevoke = secondRepo.setConsent(false);
      final racedResult = await racedSave;
      expect((await racedRevoke).isSuccess, isTrue);
      await _until(() => !firstRepo.consentConfirmed);
      final racedRows = (await firstRepo.listConversations()).valueOrNull!;
      expect(racedRows.length, racedResult.isSuccess ? 1 : 0);
      final result = await firstRepo.saveConversation(
        requestId: '00000000-0000-4000-8000-000000000007',
        messages: const [
          ConversationMessage(role: 'user', content: 'synthetic-sentinel-07'),
        ],
      );
      expect(result.failureOrNull?.code, DomainErrorCode.consentRequired);
      expect(
        (await firstRepo.listConversations()).valueOrNull?.length,
        racedRows.length,
      );
      expect((await secondRepo.setConsent(true)).isSuccess, isTrue);
      await _until(() => firstRepo.consentConfirmed);
      first.realtime.disconnect();
      expect(firstRepo.consentConfirmed, isFalse);
      expect(
        (await firstRepo.saveConversation(
          requestId: '00000000-0000-4000-8000-000000000008',
          messages: const [
            ConversationMessage(role: 'user', content: 'offline-sentinel-07'),
          ],
        )).failureOrNull?.code,
        DomainErrorCode.consentRequired,
      );
    } finally {
      firstRepo.dispose();
      secondRepo.dispose();
      await first.dispose();
      await second.dispose();
    }
  }, skip: localUrl.isEmpty || localKey.isEmpty);
}

Future<void> _until(bool Function() condition) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  throw StateError('Consent event did not arrive');
}
