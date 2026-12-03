import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/librarian/presentation/librarian_page.dart';
import 'package:pogeunmungo/features/librarian/domain/conversation_message.dart';
import 'package:pogeunmungo/features/librarian/data/memory_conversation_records.dart';
import 'package:pogeunmungo/shared/result/result.dart';

void _noRecommendation(String? feeling, String? restGoal) {}
Future<void> _noSpeech() async {}

void main() {
  testWidgets('remote consent revoke hides the save action', (tester) async {
    final changes = StreamController<bool>.broadcast();
    addTearDown(changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: LibrarianPage(
            feelingOptions: const {},
            restGoalOptions: const {},
            onRecommendationRequested: _noRecommendation,
            playSpeech: _noSpeech,
            stopSpeech: _noSpeech,
            consentConfirmed: () => true,
            consentChanges: changes.stream,
            onSaveConversation: (_) async => Success(
              SavedConversation(
                id: '00000000-0000-4000-8000-000000000001',
                savedAt: DateTime.utc(2026),
                messages: const [],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('대화 끝내기'));
    await tester.pump();
    expect(find.text('이 대화 저장'), findsOneWidget);
    changes.add(false);
    await tester.pump();
    expect(find.text('이 대화 저장'), findsNothing);
  });
  testWidgets(
    'safety guidance switches to approved sad frame and back to idle on reopen',
    (tester) async {
      Widget page() => const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: LibrarianPage(
          feelingOptions: {},
          restGoalOptions: {},
          onRecommendationRequested: _noRecommendation,
          playSpeech: _noSpeech,
          stopSpeech: _noSpeech,
          librarianAsset: 'assets/images/characters/animation/frames/mongle/expression_neutral/00.png',
        ),
      );
      await tester.pumpWidget(MaterialApp(home: page()));
      await tester.tap(find.text('안전 안내 보기'));
      await tester.pumpAndSettle();
      final image = tester.widget<Image>(find.byType(Image).first);
      expect((image.image as AssetImage).assetName, contains('expression_sad'));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MaterialApp(home: page()));
      final idle = tester.widget<Image>(find.byType(Image).first);
      expect(
        (idle.image as AssetImage).assetName,
        contains('expression_neutral'),
      );
    },
  );
  testWidgets('conversation is sent only after explicit save tap', (
    tester,
  ) async {
    var calls = 0;
    List<ConversationMessage>? sent;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: LibrarianPage(
            feelingOptions: const {},
            restGoalOptions: const {},
            onRecommendationRequested: (_, _) {},
            playSpeech: () async {},
            stopSpeech: () async {},
            onSaveConversation: (messages) async {
              calls++;
              sent = messages;
              return Success(
                SavedConversation(
                  id: '00000000-0000-4000-8000-000000000001',
                  savedAt: DateTime.utc(2026),
                  messages: const [],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('대화 끝내기'));
    await tester.pump();
    expect(calls, 0);
    await tester.tap(find.text('이 대화 저장'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(sent?.first.content, '안녕하세요. 편하게 둘러보셔도 좋아요.');
    expect(find.text('대화가 저장됐어요.'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, '이 대화 저장'))
          .onPressed,
      isNull,
    );
  });

  testWidgets('choice flow hands off selections without a saved conversation', (
    tester,
  ) async {
    String? feeling;
    String? goal;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: LibrarianPage(
            feelingOptions: const {'tired_day': '지친 하루 끝에'},
            restGoalOptions: const {'comfort': '공감과 위로'},
            onRecommendationRequested: (f, g) {
              feeling = f;
              goal = g;
            },
            playSpeech: () async {},
            stopSpeech: () async {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('이야기 시작하기'));
    await tester.pump();
    await tester.tap(find.text('이야기 나누기'));
    await tester.pump();
    await tester.tap(find.text('지친 하루 끝에'));
    await tester.pump();
    await tester.tap(find.text('공감과 위로'));
    await tester.pump();
    expect(feeling, 'tired_day');
    expect(goal, 'comfort');
    expect(find.text('어울리는 책 한 권을 찾아볼게요.'), findsOneWidget);
  });

  testWidgets('safety choice stops speech and blocks recommendation', (
    tester,
  ) async {
    var stopped = 0;
    var recommendations = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: LibrarianPage(
          feelingOptions: const {},
          restGoalOptions: const {},
          onRecommendationRequested: (_, _) => recommendations++,
          playSpeech: () async {},
          stopSpeech: () async => stopped++,
          onSaveConversation: (_) async => throw StateError('must not save'),
          onClose: () {},
        ),
      ),
    );
    await tester.tap(find.text('안전 안내 보기'));
    await tester.pump();
    expect(stopped, greaterThan(0));
    expect(recommendations, 0);
    expect(find.text('서점으로 돌아가기'), findsOneWidget);
    expect(find.text('이야기 시작하기'), findsNothing);
    expect(find.text('이 대화 저장'), findsNothing);
  });
}
