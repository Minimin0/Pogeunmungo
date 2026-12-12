import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/guest_journey_page.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/shared/audio/sfx_id.dart';
import 'package:pogeunmungo/shared/audio/sfx_scope.dart';

import '../../support/recording_sfx_player.dart';

void main() {
  testWidgets('entrance, recommendation and exit request stable SFX IDs', (
    tester,
  ) async {
    final recorder = RecordingSfxPlayer();
    final catalog = LocalCatalogRepository(
      loader: () async =>
          File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
    );
    await tester.runAsync(catalog.list);
    await tester.pumpWidget(
      SfxScope(
        player: recorder,
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: GuestJourneyPage(catalog: catalog),
          ),
        ),
      ),
    );
    await tester.tap(find.text('서점에 들어가기'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(recorder.played, contains(SfxId.doorBell));
    await tester.tap(find.byKey(const Key('space_menu_toggle')));
    await tester.pump();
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
