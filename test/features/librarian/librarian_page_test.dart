import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/librarian/presentation/librarian_page.dart';
import 'package:pogeunmungo/features/librarian/domain/conversation_message.dart';
import 'package:pogeunmungo/features/librarian/data/memory_conversation_records.dart';
import 'package:pogeunmungo/shared/result/result.dart';

void _noRecommendation(String? feeling, String? restGoal, String? genre) {}
Future<void> _noSpeech() async {}

void main() {
  testWidgets('optional genre choices stay reachable on a small iPhone', (
    tester,
  ) async {
    String? selectedGenre;
    tester.view.physicalSize = const Size(390, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: LibrarianPage(
            feelingOptions: const {'tired_day': '지친 하루 끝에'},
            restGoalOptions: const {'comfort': '공감과 위로'},
            genreOptions: const {
              'essay': '에세이',
              'novel': '소설',
              'humanities': '인문',
              'self_help': '자기계발',
            },
            onRecommendationRequested: (_, _, genre) => selectedGenre = genre,
            playSpeech: _noSpeech,
            stopSpeech: _noSpeech,
          ),
        ),
      ),
    );
    for (final choice in ['이야기 시작하기', '이야기 나누기', '지친 하루 끝에', '공감과 위로']) {
      await tester.ensureVisible(find.text(choice));
      await tester.pump();
      await tester.tap(find.text(choice));
      await tester.pump();
    }
    expect(find.text('상관없어요'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('자기계발'), 120);
    expect(find.text('자기계발'), findsOneWidget);
    await tester.tap(find.text('자기계발'));
    await tester.pump();
    expect(selectedGenre, 'self_help');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'C01 keeps the approved scene and a scrollable dialogue sheet on a small iPhone',
    (tester) async {
      tester.view.physicalSize = const Size(390, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: LibrarianPage(
              feelingOptions: {
                'tired_day': '지친 하루 끝에',
                'anxious_night': '불안한 밤에',
                'hard_relationships': '관계가 힘들 때',
                'self_doubt': '나를 미워하게 될 때',
                'fresh_start': '다시 시작하고 싶을 때',
              },
              restGoalOptions: {},
              genreOptions: {},
              onRecommendationRequested: _noRecommendation,
              playSpeech: _noSpeech,
              stopSpeech: _noSpeech,
              librarianAsset: 'assets/images/characters/animation/frames/mongle/expression_neutral/00.png',
            ),
          ),
        ),
      );
      expect(
        find.image(const AssetImage('assets/guest_journey/shop_empty.png')),
        findsOneWidget,
      );
      expect(
        find.image(
          const AssetImage('assets/guest_journey/counter_labeled.png'),
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('대화 닫기'), findsOneWidget);
      expect(find.byKey(const ValueKey('mongle_idle_0')), findsOneWidget);
      await tester.tap(find.text('이야기 시작하기'));
      await tester.pump();
      expect(find.text('어서 오세요,\n오늘은 어떻게 보내고 싶나요?'), findsOneWidget);
      expect(find.text('저장 안 함'), findsOneWidget);
      expect(find.text('지금의 마음을 편한 방식으로 전해 주세요.'), findsOneWidget);
      await tester.tap(find.text('이야기 나누기'));
      await tester.pump();
      await tester.scrollUntilVisible(find.text('다시 시작하고 싶을 때'), 160);
      expect(find.text('다시 시작하고 싶을 때'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('안전 안내 보기'), 160);
      await tester.tap(find.text('안전 안내 보기'));
      await tester.pump();
      expect(find.textContaining('지금 안전이 걱정된다면'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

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
            genreOptions: const {},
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
          genreOptions: {},
          onRecommendationRequested: _noRecommendation,
          playSpeech: _noSpeech,
          stopSpeech: _noSpeech,
          librarianAsset: 'assets/images/characters/animation/frames/mongle/expression_neutral/00.png',
        ),
      );
      await tester.pumpWidget(MaterialApp(home: page()));
      await tester.tap(find.text('안전 안내 보기'));
      await tester.pumpAndSettle();
      final image = tester.widget<Image>(
        find.byKey(const ValueKey('mongle_sad_0')),
      );
      expect((image.image as AssetImage).assetName, contains('expression_sad'));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MaterialApp(home: page()));
      final idle = tester.widget<Image>(
        find.byKey(const ValueKey('mongle_idle_0')),
      );
      expect((idle.image as AssetImage).assetName, contains('idle/00.png'));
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
            genreOptions: const {},
            onRecommendationRequested: (_, _, _) {},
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

  testWidgets(
    'genre choice reaches recommendation but stays out of saved conversation',
    (tester) async {
      String? feeling;
      String? goal;
      String? selectedGenre;
      List<ConversationMessage>? savedMessages;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: LibrarianPage(
              feelingOptions: const {'tired_day': '지친 하루 끝에'},
              restGoalOptions: const {'comfort': '공감과 위로'},
              genreOptions: const {'essay': '에세이'},
              onRecommendationRequested: (f, g, genre) {
                feeling = f;
                goal = g;
                selectedGenre = genre;
              },
              playSpeech: () async {},
              stopSpeech: () async {},
              consentConfirmed: () => true,
              onSaveConversation: (messages) async {
                savedMessages = messages;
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
      await tester.tap(find.text('이야기 시작하기'));
      await tester.pump();
      await tester.tap(find.text('이야기 나누기'));
      await tester.pump();
      await tester.tap(find.text('지친 하루 끝에'));
      await tester.pump();
      await tester.tap(find.text('공감과 위로'));
      await tester.pump();
      expect(find.text('상관없어요'), findsOneWidget);
      await tester.tap(find.text('에세이'));
      await tester.pump();
      expect(feeling, 'tired_day');
      expect(goal, 'comfort');
      expect(selectedGenre, 'essay');
      expect(find.text('어울리는 책 한 권을 찾아볼게요.'), findsOneWidget);
      await tester.tap(find.text('대화 끝내기'));
      await tester.pump();
      await tester.tap(find.text('이 대화 저장'));
      await tester.pump();
      expect(
        savedMessages?.map((message) => message.content),
        isNot(contains('에세이')),
      );
    },
  );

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
          genreOptions: const {},
          onRecommendationRequested: (_, _, _) => recommendations++,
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
