import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/guest_journey_page.dart';
import 'package:pogeunmungo/shared/audio/sfx_id.dart';
import 'package:pogeunmungo/shared/audio/sfx_scope.dart';

import '../../support/recording_sfx_player.dart';

void main() {
  testWidgets('entrance, recommendation and exit request stable SFX IDs', (
    tester,
  ) async {
    final recorder = RecordingSfxPlayer();
    await tester.pumpWidget(
      SfxScope(
        player: recorder,
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: GuestJourneyPage(),
          ),
        ),
      ),
    );
    await tester.tap(find.text('서점에 들어가기'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(recorder.played, contains(SfxId.doorBell));
    await tester.tap(find.text('몽글과 이야기'));
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.text('이야기 시작하기'));
    await tester.pumpAndSettle();
    if (find.text('책 한 권 만나기').evaluate().isEmpty) {
      await tester.tap(find.text('이야기 시작하기'));
      await tester.pumpAndSettle();
    }
    for (
      var attempt = 0;
      attempt < 2 && !recorder.played.contains(SfxId.bookPlace);
      attempt++
    ) {
      await tester.tap(find.text('책 한 권 만나기'));
      await tester.pumpAndSettle();
    }
    for (
      var attempt = 0;
      attempt < 2 && !recorder.played.contains(SfxId.bookPlace);
      attempt++
    ) {
      await tester.tap(find.text('공감과 위로'));
      await tester.pumpAndSettle();
    }
    expect(recorder.played, contains(SfxId.bookPlace));
    expect(recorder.played, contains(SfxId.cardAppear));
    await tester.tap(find.text('다른 책 보기'));
    await tester.pumpAndSettle();
    expect(recorder.played, contains(SfxId.pageTurn));
  });
}
