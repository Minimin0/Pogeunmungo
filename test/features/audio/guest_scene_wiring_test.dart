import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/guest_journey_page.dart';
import 'package:pogeunmungo/features/audio/domain/audio_controller.dart';
import 'package:pogeunmungo/features/audio/domain/scene_audio.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';

import 'audio_controller_test.dart' show FakeAudioPort;

void main() {
  testWidgets('서점·사서·휴식·퇴장에 맞춰 장면 음악이 바뀐다', (tester) async {
    final ports = {
      for (final channel in AudioChannel.values) channel: FakeAudioPort(),
    };
    final audio = AudioController(ports);
    final scene = SceneAudio(audio, crossfade: Duration.zero);
    final catalog = LocalCatalogRepository(
      loader: () async =>
          File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
    );
    await tester.runAsync(catalog.list);
    // 장면 전환·루트 애니메이션이 끝나도록 충분히 흘려보낸다(ticker가 있어 pumpAndSettle 불가).
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    String? music() => audio.stateOf(AudioChannel.music).sourceId;
    String track(AudioScene s) => SceneAudio.defaultTracks[s]!.music;

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: GuestJourneyPage(
            catalog: catalog,
            audio: audio,
            sceneAudio: scene,
          ),
        ),
      ),
    );
    expect(music(), isNull, reason: '입장 전에는 음악이 없다');

    await tester.tap(find.text('서점에 들어가기'));
    await settle();
    expect(music(), track(AudioScene.shop));

    await tester.tap(find.byKey(const Key('space_menu_toggle')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('space_menu_librarianCounter')));
    await settle();
    expect(music(), track(AudioScene.librarian));

    await tester.tap(find.byTooltip('대화 닫기'));
    await settle();
    expect(music(), track(AudioScene.shop), reason: '사서에서 돌아오면 서점 음악');

    await tester.tap(find.byKey(const Key('space_menu_toggle')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('space_menu_myRoom')));
    await settle();
    expect(find.text('나만의 방'), findsOneWidget);
    expect(
      audio.stateOf(AudioChannel.music).phase,
      isNot(AudioPhase.playing),
      reason: '휴식 화면이 음악을 직접 다룬다',
    );
    expect(find.text('LP를 골라 보세요'), findsOneWidget, reason: '나만의 방 LP 바');

    await tester.pageBack();
    await settle();
    expect(music(), track(AudioScene.shop), reason: '휴식에서 돌아오면 서점 음악');

    await tester.tap(find.byKey(const Key('space_menu_toggle')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('space_menu_exit')));
    await settle();
    expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.idle);
  });
}
