import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/librarian/presentation/librarian_page.dart';

void main() {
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
  });
}
