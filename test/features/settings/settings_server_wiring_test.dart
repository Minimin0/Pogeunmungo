import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/app_services.dart';
import 'package:pogeunmungo/features/audio/domain/audio_controller.dart';
import 'package:pogeunmungo/features/auth/domain/auth_snapshot.dart';
import 'package:pogeunmungo/features/librarian/data/memory_conversation_records.dart';
import 'package:pogeunmungo/features/librarian/domain/conversation_message.dart';
import 'package:pogeunmungo/features/settings/data/supabase_private_data_repository.dart';
import 'package:pogeunmungo/features/settings/presentation/settings_page.dart';
import 'package:pogeunmungo/shared/result/result.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';

import '../../support/fake_auth_repository.dart';

const userA = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const recordId = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';

class FakePrivateData implements PrivateDataRepository {
  bool consent = false;
  double music = 0.4;
  int loads = 0;
  bool failLoads = false;
  final records = <SavedConversation>[];

  UserPreferences get preferences => UserPreferences(
    musicVolume: music,
    natureVolume: 0.4,
    sfxVolume: 0.4,
    voiceSfxEnabled: true,
    saveConversations: consent,
  );

  @override
  bool get consentConfirmed => consent;
  @override
  Stream<bool> get consentChanges => const Stream.empty();

  @override
  Future<Result<UserPreferences>> loadPreferences() async {
    loads++;
    if (failLoads) {
      return Failure(DomainFailure.of(DomainErrorCode.networkUnavailable));
    }
    return Success(preferences);
  }

  @override
  Future<Result<UserPreferences>> setConsent(bool allowed) async {
    consent = allowed;
    return Success(preferences);
  }

  @override
  Future<Result<UserPreferences>> updateVolume(
    AudioChannel channel,
    double value,
  ) async {
    if (channel == AudioChannel.music) music = value;
    return Success(preferences);
  }

  @override
  Future<Result<UserPreferences>> updateVoice(bool enabled) async =>
      Success(preferences);

  @override
  Future<Result<SavedConversation>> saveConversation({
    required String requestId,
    required List<ConversationMessage> messages,
  }) async => throw StateError('not used by settings');

  @override
  Future<Result<List<SavedConversation>>> listConversations() async =>
      Success(List.of(records));

  @override
  Future<Result<SavedConversation>> getConversation(String id) async =>
      Success(records.singleWhere((record) => record.id == id));

  @override
  Future<Result<void>> deleteConversation(String? id) async {
    records.removeWhere((record) => id == null || record.id == id);
    return const Success(null);
  }

  @override
  void dispose() {}
}

void main() {
  testWidgets('settings uses server preferences and selected conversation', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    auth.emit(
      AuthSnapshot.authenticated(
        userId: userA,
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    final server = FakePrivateData();
    server.failLoads = true;
    final services = AppServices.local(auth: auth);
    server.records.add(
      SavedConversation(
        id: recordId,
        savedAt: DateTime.utc(2026),
        messages: const ['합성 저장 문장'],
      ),
    );
    addTearDown(() async {
      server.dispose();
      services.dispose();
      await auth.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          conversations: services.conversations,
          history: services.history,
          audio: services.audio,
          auth: auth,
          privateData: server,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('대화 저장 동의'));
    await tester.pumpAndSettle();
    expect(find.text('다시 시도'), findsOneWidget);
    server.failLoads = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(server.consent, isTrue);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('오디오 설정'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider).first, const Offset(70, 0));
    await tester.pumpAndSettle();
    expect(server.music, greaterThan(0.4));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('대화 기록'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장된 대화 보기'));
    await tester.pumpAndSettle();
    expect(find.text('합성 저장 문장'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(find.text('합성 저장 문장'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await tester.tap(find.text('대화 기록'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장된 대화 보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이 대화 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제하기'));
    await tester.pumpAndSettle();
    expect(server.records, isEmpty);
    expect(find.text('저장된 대화가 없어요.'), findsOneWidget);
    expect(server.loads, greaterThan(0));
  });
}
