import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/audio/data/silent_audio_port.dart';
import 'package:pogeunmungo/features/audio/domain/audio_controller.dart';
import 'package:pogeunmungo/features/auth/domain/auth_snapshot.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/librarian/data/memory_conversation_records.dart';
import 'package:pogeunmungo/features/recommendation/data/memory_recommendation_history.dart';
import 'package:pogeunmungo/features/settings/presentation/settings_page.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';

import '../../support/fake_auth_repository.dart';

const userA = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const userB = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
const recordId = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';

Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeAuthRepository auth;
  late LocalCatalogRepository catalog;
  late MemoryRecommendationHistory history;
  late MemoryConversationRecords conversations;
  late AudioController audio;

  setUp(() {
    auth = FakeAuthRepository();
    catalog = LocalCatalogRepository(
      loader: () async =>
          File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
    );
    history = MemoryRecommendationHistory(catalog: catalog, auth: auth);
    conversations = MemoryConversationRecords(auth: auth);
    audio = AudioController({
      for (final channel in AudioChannel.values)
        channel: const SilentAudioPort(),
    });
  });

  tearDown(() async {
    history.dispose();
    conversations.dispose();
    await audio.disposeAudio();
    await auth.dispose();
  });

  test(
    'guest cannot save; consent defaults false; revoke aborts pending save',
    () async {
      expect(conversations.saveConversations, isFalse);
      expect(
        conversations.setConsent(true).failureOrNull?.code,
        DomainErrorCode.unauthenticated,
      );
      expect(
        (await conversations.save(
          id: recordId,
          messages: ['합성 대화'],
        )).failureOrNull?.code,
        DomainErrorCode.unauthenticated,
      );
      auth.emit(
        AuthSnapshot.authenticated(
          userId: userA,
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );
      await flush();
      expect(conversations.setConsent(true).isSuccess, isTrue);
      final pending = conversations.save(id: recordId, messages: ['합성 대화']);
      conversations.setConsent(false);
      expect((await pending).isSuccess, isFalse);
      expect((await conversations.list()).valueOrNull, isEmpty);
    },
  );

  test(
    'delete one/all and account switching isolate conversation records',
    () async {
      auth.emit(
        AuthSnapshot.authenticated(
          userId: userA,
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );
      await flush();
      conversations.setConsent(true);
      expect(
        (await conversations.save(id: recordId, messages: ['합성 대화'])).isSuccess,
        isTrue,
      );
      expect(
        (await conversations.save(
          id: recordId,
          messages: ['중복'],
        )).failureOrNull?.code,
        DomainErrorCode.conflict,
      );
      expect((await conversations.list()).valueOrNull, hasLength(1));
      expect((await conversations.delete(recordId)).isSuccess, isTrue);
      expect((await conversations.list()).valueOrNull, isEmpty);
      await conversations.save(id: recordId, messages: ['합성 대화']);
      expect((await conversations.deleteAll()).isSuccess, isTrue);
      await conversations.save(id: recordId, messages: ['합성 대화']);
      auth.emit(
        AuthSnapshot.authenticated(
          userId: userB,
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );
      await flush();
      expect(conversations.saveConversations, isFalse);
      expect((await conversations.list()).valueOrNull, isEmpty);
    },
  );

  test('history keeps minimal offer and response, rejects stale version, clears on switch', () async {
    final version = (await catalog.catalogVersion()).valueOrNull!;
    final book = (await catalog.list()).valueOrNull!.first;
    final requestId = newRecommendationRequestId();
    expect(
      (await history.recordOffer(
        book: book,
        catalogVersion: 'stale',
        requestId: requestId,
      )).failureOrNull?.code,
      DomainErrorCode.catalogMismatch,
    );
    expect(
      (await history.recordOffer(
        book: book,
        catalogVersion: version,
        requestId: requestId,
      )).isSuccess,
      isTrue,
    );
    expect(
      (await history.recordOffer(
        book: book,
        catalogVersion: version,
        requestId: requestId,
      )).isSuccess,
      isTrue,
    );
    expect(
      (await history.respond(
        requestId,
        RecommendationResponse.accepted,
      )).isSuccess,
      isTrue,
    );
    expect(
      (await history.respond(
        requestId,
        RecommendationResponse.declined,
      )).failureOrNull?.code,
      DomainErrorCode.conflict,
    );
    final items = (await history.list()).valueOrNull!;
    expect(items, hasLength(1));
    expect(items.single.bookId, book.id);
    expect(items.single.response, RecommendationResponse.accepted);
    auth.emit(
      AuthSnapshot.authenticated(
        userId: userB,
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    await flush();
    expect((await history.list()).valueOrNull, isEmpty);
  });

  test(
    'audio settings change volume, voice and mute without playback',
    () async {
      await audio.setVolume(AudioChannel.music, 0.7);
      await audio.setVolume(AudioChannel.effects, 0.2);
      await audio.setVoiceSfxEnabled(false);
      await audio.setMuted(true);
      expect(audio.stateOf(AudioChannel.music).volume, 0.7);
      expect(audio.stateOf(AudioChannel.voice).volume, 0.2);
      expect(audio.voiceSfxEnabled, isFalse);
      expect(audio.stateOf(AudioChannel.music).muted, isTrue);
      expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.idle);
    },
  );

  testWidgets('settings guest access and audio controls stay in one route', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          conversations: conversations,
          history: history,
          audio: audio,
          auth: auth,
        ),
      ),
    );
    expect(find.textContaining('게스트 ·'), findsOneWidget);
    await tester.tap(find.text('대화 저장 동의'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('오디오 설정'));
    await tester.pumpAndSettle();
    expect(find.text('전체 음소거'), findsOneWidget);
  });

  testWidgets(
    'account deletion cannot show completion without server confirmation',
    (tester) async {
      auth.emit(
        AuthSnapshot.authenticated(
          userId: userA,
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: SettingsPage(
            conversations: conversations,
            history: history,
            audio: audio,
            auth: auth,
          ),
        ),
      );
      await tester.tap(find.text('개인정보 및 계정'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('계정 삭제'));
      await tester.pumpAndSettle();
      expect(find.textContaining('보안 검증이 완료된 뒤'), findsOneWidget);
      expect(find.text('계정 삭제 완료'), findsNothing);
    },
  );

  testWidgets('saved conversation can be read and individually deleted', (
    tester,
  ) async {
    auth.emit(
      AuthSnapshot.authenticated(
        userId: userA,
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    await tester.runAsync(() async {
      await flush();
      conversations.setConsent(true);
      await conversations.save(id: recordId, messages: ['합성 대화 문장']);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          conversations: conversations,
          history: history,
          audio: audio,
          auth: auth,
        ),
      ),
    );
    await tester.tap(find.text('대화 기록'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장된 대화 보기'));
    await tester.pumpAndSettle();
    expect(find.text('합성 대화 문장'), findsOneWidget);
    await tester.tap(find.text('이 대화 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제하기'));
    await tester.pumpAndSettle();
    expect(find.text('저장된 대화가 없어요.'), findsOneWidget);
  });

  testWidgets(
    'recommendation history opens a synthetic book card and returns',
    (tester) async {
      await tester.runAsync(() async {
        final book = (await catalog.list()).valueOrNull!.first;
        final version = (await catalog.catalogVersion()).valueOrNull!;
        await history.recordOffer(
          book: book,
          catalogVersion: version,
          requestId: newRecommendationRequestId(),
        );
      });
      await tester.pumpWidget(
        MaterialApp(
          home: SettingsPage(
            conversations: conversations,
            history: history,
            audio: audio,
            auth: auth,
          ),
        ),
      );
      await tester.tap(find.text('추천 이력'));
      await tester.pumpAndSettle();
      expect(find.text('합성 도서 1 (테스트 전용)'), findsOneWidget);
      await tester.tap(find.text('합성 도서 1 (테스트 전용)'));
      await tester.pumpAndSettle();
      expect(find.text('추천 도서 카드'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('합성 도서 1 (테스트 전용)'), findsOneWidget);
    },
  );
}
