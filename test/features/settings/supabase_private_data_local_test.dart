import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/audio/domain/audio_controller.dart';
import 'package:pogeunmungo/features/auth/data/supabase_auth_repository.dart';
import 'package:pogeunmungo/features/auth/domain/auth_snapshot.dart';
import 'package:pogeunmungo/features/librarian/domain/conversation_message.dart';
import 'package:pogeunmungo/features/settings/data/supabase_private_data_repository.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_auth_repository.dart';

const localUrl = String.fromEnvironment('LOCAL_SUPABASE_URL');
const localKey = String.fromEnvironment('LOCAL_SUPABASE_KEY');

void main() {
  test(
    'local product preferences and conversations isolate two users',
    () async {
      expect(Uri.parse(localUrl).host, '127.0.0.1');
      const authOptions = AuthClientOptions(
        authFlowType: AuthFlowType.implicit,
      );
      final client = SupabaseClient(
        localUrl,
        localKey,
        authOptions: authOptions,
      );
      final otherClient = SupabaseClient(
        localUrl,
        localKey,
        authOptions: authOptions,
      );
      final auth = SupabaseAuthRepository(client);
      final otherAuth = SupabaseAuthRepository(otherClient);
      final repo = SupabasePrivateDataRepository(client, auth);
      final otherRepo = SupabasePrivateDataRepository(otherClient, otherAuth);
      final consentEvents = <bool>[];
      final consentSubscription = repo.consentChanges.listen(consentEvents.add);
      addTearDown(consentSubscription.cancel);
      final nonce = List.generate(
        12,
        (_) => Random.secure().nextInt(16).toRadixString(16),
      ).join();
      final requestId = '00000000-0000-4000-8000-$nonce';
      final secondId = '00000000-0000-4000-8001-$nonce';
      try {
        expect(
          (await repo.loadPreferences()).failureOrNull?.code,
          DomainErrorCode.unauthenticated,
        );
        await auth.signUp(
          'domaina06-a-$nonce@example.invalid',
          'Synthetic-$nonce',
        );
        await otherAuth.signUp(
          'domaina06-b-$nonce@example.invalid',
          'Synthetic-$nonce',
        );
        await Future<void>.delayed(Duration.zero);
        final delayedServer = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          0,
        );
        final pendingResponse = Completer<HttpResponse>();
        delayedServer.listen((request) {
          if (request.uri.path.contains('user_preferences') &&
              !pendingResponse.isCompleted) {
            pendingResponse.complete(request.response);
          } else {
            request.response.statusCode = 503;
            request.response.close();
          }
        });
        final delayedClient = SupabaseClient(
          'http://127.0.0.1:${delayedServer.port}',
          localKey,
          authOptions: const AuthClientOptions(
            authFlowType: AuthFlowType.implicit,
            autoRefreshToken: false,
          ),
        );
        final switchingAuth = FakeAuthRepository();
        try {
          await delayedClient.auth.setInitialSession(
            jsonEncode(client.auth.currentSession!.toJson()),
          );
          switchingAuth.emit(
            AuthSnapshot.authenticated(
              userId: auth.current.userId!,
              expiresAt: auth.current.expiresAt!,
            ),
          );
          final delayedRepo = SupabasePrivateDataRepository(
            delayedClient,
            switchingAuth,
          );
          expect(
            (await delayedRepo.saveConversation(
              requestId: requestId,
              messages: const [
                ConversationMessage(
                  role: 'user',
                  content: 'never-sent-synthetic',
                ),
              ],
            )).failureOrNull?.code,
            DomainErrorCode.consentRequired,
          );
          expect(pendingResponse.isCompleted, isFalse);
          final pendingRead = delayedRepo.loadPreferences();
          final response = await pendingResponse.future.timeout(
            const Duration(seconds: 5),
          );
          switchingAuth.emit(
            AuthSnapshot.authenticated(
              userId: otherAuth.current.userId!,
              expiresAt: otherAuth.current.expiresAt!,
            ),
          );
          await Future<void>.delayed(Duration.zero);
          response.headers.contentType = ContentType.json;
          response.write('[]');
          await response.close();
          expect(
            (await pendingRead).failureOrNull?.code,
            DomainErrorCode.forbidden,
          );
          expect(delayedRepo.cachedPreferences, isNull);
          delayedRepo.dispose();
        } finally {
          await delayedClient.dispose();
          await switchingAuth.dispose();
          await delayedServer.close(force: true);
        }
        final offlineClient = SupabaseClient(
          'http://127.0.0.1:55699',
          localKey,
          authOptions: const AuthClientOptions(
            authFlowType: AuthFlowType.implicit,
            autoRefreshToken: false,
          ),
        );
        try {
          await offlineClient.auth.setInitialSession(
            jsonEncode(client.auth.currentSession!.toJson()),
          );
          final offlineRepo = SupabasePrivateDataRepository(
            offlineClient,
            SupabaseAuthRepository(offlineClient),
          );
          expect(
            (await offlineRepo.loadPreferences()).failureOrNull?.code,
            DomainErrorCode.networkUnavailable,
          );
          offlineRepo.dispose();
        } finally {
          await offlineClient.dispose();
        }
        final initial = await repo.loadPreferences();
        expect(initial.valueOrNull?.saveConversations, isFalse);
        expect(initial.valueOrNull?.musicVolume, 0.4);
        expect(
          (await repo.updateVolume(AudioChannel.music, 0.7)).isSuccess,
          isTrue,
        );
        expect(
          (await repo.updateVoice(false)).valueOrNull?.voiceSfxEnabled,
          isFalse,
        );
        expect((await repo.loadPreferences()).valueOrNull?.musicVolume, 0.7);

        expect(
          (await repo.saveConversation(
            requestId: requestId,
            messages: const [
              ConversationMessage(role: 'user', content: 'synthetic'),
            ],
          )).failureOrNull?.code,
          DomainErrorCode.consentRequired,
        );
        expect((await repo.listConversations()).valueOrNull, isEmpty);
        final grant = await repo.setConsent(true);
        expect(
          grant.valueOrNull?.saveConversations,
          isTrue,
          reason:
              'grant=${grant.failureOrNull?.code}; '
              'repo=${identityHashCode(repo)}, events=$consentEvents',
        );
        for (var i = 0; i < 50 && !repo.consentConfirmed; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        expect(repo.consentConfirmed, isTrue);
        final saved = await repo.saveConversation(
          requestId: requestId,
          messages: const [
            ConversationMessage(role: 'user', content: 'synthetic first'),
            ConversationMessage(role: 'librarian', content: 'synthetic reply'),
          ],
        );
        expect(saved.valueOrNull?.messages, [
          'synthetic first',
          'synthetic reply',
        ]);
        final consentBeforeDuplicate = repo.consentConfirmed;
        final realtimeBeforeDuplicate = client.realtime.isConnected;
        final duplicate = await repo.saveConversation(
          requestId: requestId,
          messages: const [
            ConversationMessage(role: 'user', content: 'changed'),
          ],
        );
        expect(
          duplicate.valueOrNull?.messages,
          ['synthetic first', 'synthetic reply'],
          reason:
              'duplicate save failed: ${duplicate.failureOrNull?.code}; '
              'repo=${identityHashCode(repo)}, '
              'consentBefore=$consentBeforeDuplicate, '
              'consentAfter=${repo.consentConfirmed}, '
              'realtimeBefore=$realtimeBeforeDuplicate, '
              'realtimeAfter=${client.realtime.isConnected}, '
              'cachedConsent=${repo.cachedPreferences?.saveConversations}, '
              'consentEvents=$consentEvents',
        );
        expect(
          (await otherRepo.loadPreferences()).valueOrNull?.saveConversations,
          isFalse,
        );
        expect((await otherRepo.listConversations()).valueOrNull, isEmpty);
        expect(
          (await otherRepo.getConversation(requestId)).failureOrNull?.code,
          DomainErrorCode.forbidden,
        );

        final pending = repo.saveConversation(
          requestId: secondId,
          messages: const [ConversationMessage(role: 'user', content: 'race')],
        );
        final revoke = repo.setConsent(false);
        expect((await pending).isSuccess, isFalse);
        expect((await revoke).valueOrNull?.saveConversations, isFalse);
        expect((await repo.listConversations()).valueOrNull?.length, 1);
        expect((await repo.deleteConversation(requestId)).isSuccess, isTrue);
        expect((await repo.listConversations()).valueOrNull, isEmpty);
        expect((await repo.deleteConversation(null)).isSuccess, isTrue);

        await auth.signOut();
        await Future<void>.delayed(Duration.zero);
        expect(repo.cachedPreferences, isNull);
        expect(repo.consentConfirmed, isFalse);
        expect(
          (await repo.listConversations()).failureOrNull?.code,
          DomainErrorCode.unauthenticated,
        );
      } finally {
        repo.dispose();
        otherRepo.dispose();
        await client.dispose();
        await otherClient.dispose();
      }
    },
    skip: localUrl.isEmpty || localKey.isEmpty,
  );
}
