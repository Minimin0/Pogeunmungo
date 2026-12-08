import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/librarian/domain/dialogue_machine.dart';
import 'package:pogeunmungo/features/librarian/presentation/mongle_animation.dart';
import 'package:pogeunmungo/app/guest_journey_page.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';

const fallback =
    'assets/images/characters/animation/frames/mongle/expression_neutral/00.png';

void main() {
  testWidgets(
    'shop stays on one open frame between blinks and under Reduce Motion',
    (tester) async {
      final catalog = LocalCatalogRepository(
        loader: () async => '{"catalogVersion":"test-empty","books":[]}',
      );
      await tester.pumpWidget(
        MaterialApp(home: GuestJourneyPage(catalog: catalog)),
      );
      await tester.tap(find.text('서점에 들어가기'));
      await tester.pump(const Duration(milliseconds: 400));
      String frame() => tester
          .widget<SpaceView>(find.byType(SpaceView))
          .sceneImages
          .single
          .assetListenable!
          .value;
      final before = frame();
      await tester.pump(const Duration(milliseconds: 360));
      expect(frame(), before);
      await tester.pump(const Duration(milliseconds: 360));
      expect(frame(), before);
      await tester.pumpWidget(const SizedBox());

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: GuestJourneyPage(catalog: catalog),
          ),
        ),
      );
      await tester.tap(find.text('서점에 들어가기'));
      await tester.pump(const Duration(milliseconds: 400));
      final reducedFrame = frame();
      await tester.pump(const Duration(seconds: 2));
      expect(frame(), reducedFrame);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('greet, talk, nod, idle and safety use original frame cadence', (
    tester,
  ) async {
    Widget page(
      DialogueState state, {
      bool revealing = true,
      bool reduced = false,
    }) => MaterialApp(
      home: Center(
        child: MongleAnimation(
          state: state,
          revealing: revealing,
          reducedMotion: reduced,
          fallbackAsset: fallback,
        ),
      ),
    );

    await tester.pumpWidget(page(DialogueState.greeting));
    expect(find.byKey(const ValueKey('mongle_greet_0')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.byKey(const ValueKey('mongle_greet_1')), findsOneWidget);
    for (var index = 0; index < 3; index++) {
      await tester.pump(const Duration(milliseconds: 220));
    }
    expect(find.byKey(const ValueKey('mongle_talk_0')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(const ValueKey('mongle_talk_1')), findsOneWidget);

    await tester.pumpWidget(page(DialogueState.purposeSelection));
    expect(find.byKey(const ValueKey('mongle_nod_0')), findsOneWidget);
    for (var index = 0; index < 4; index++) {
      await tester.pump(const Duration(milliseconds: 220));
    }
    expect(find.byKey(const ValueKey('mongle_talk_0')), findsOneWidget);
    await tester.pumpWidget(
      page(DialogueState.purposeSelection, revealing: false),
    );
    expect(find.byKey(const ValueKey('mongle_idle_0')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 360));
    expect(find.byKey(const ValueKey('mongle_idle_1')), findsOneWidget);

    await tester.pumpWidget(page(DialogueState.safetyGuidance));
    expect(find.byKey(const ValueKey('mongle_sad_0')), findsOneWidget);
    await tester.pumpWidget(page(DialogueState.greeting, reduced: true));
    final frame = find.byType(Image).first;
    final before = (tester.widget<Image>(frame).image as AssetImage).assetName;
    await tester.pump(const Duration(seconds: 2));
    expect((tester.widget<Image>(frame).image as AssetImage).assetName, before);
    await tester.pumpWidget(const SizedBox());
  });
}
