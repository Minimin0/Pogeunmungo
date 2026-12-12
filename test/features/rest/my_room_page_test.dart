import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/audio/domain/audio_controller.dart';
import 'package:pogeunmungo/features/rest/domain/lp_catalog.dart';
import 'package:pogeunmungo/features/rest/presentation/my_room_page.dart';
import 'package:pogeunmungo/shared/assets/app_assets.dart';

import '../audio/audio_controller_test.dart' show FakeAudioPort;

class _Harness {
  _Harness() {
    ports = {for (final c in AudioChannel.values) c: FakeAudioPort()};
    audio = AudioController(ports);
  }

  late final Map<AudioChannel, FakeAudioPort> ports;
  late final AudioController audio;
}

Future<_Harness> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = _Harness();
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: MyRoomPage(audio: h.audio),
      ),
    ),
  );
  return h;
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

String _background(WidgetTester tester) {
  final image = tester.widget<Image>(
    find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is AssetImage &&
          ((w.image as AssetImage).assetName == AppAssets.myRoomValley ||
              (w.image as AssetImage).assetName == AppAssets.myRoomMountain),
    ),
  );
  return (image.image as AssetImage).assetName;
}

void main() {
  testWidgets('F01 첫 화면: LP 바와 자연 소리 칩 4개, 계곡 풍경', (tester) async {
    await _open(tester);
    expect(find.text('나만의 방'), findsOneWidget);
    expect(find.text('혼자 듣는 조용한 방'), findsOneWidget);
    expect(find.text('LP를 골라 보세요'), findsOneWidget);
    for (final sound in natureSounds) {
      expect(find.byKey(Key('my_room_nature_${sound.id}')), findsOneWidget);
    }
    expect(_background(tester), AppAssets.myRoomValley);
  });

  testWidgets('F07 산 보기 토글은 풍경만 바꾸고 소리는 건드리지 않는다', (tester) async {
    final h = await _open(tester);
    await _tap(tester, 'my_room_view_mountain');
    expect(_background(tester), AppAssets.myRoomMountain);
    await _tap(tester, 'my_room_view_valley');
    expect(_background(tester), AppAssets.myRoomValley);
    expect(h.audio.stateOf(AudioChannel.music).phase, AudioPhase.idle);
  });

  testWidgets('F02~F04: LP를 고르면 "이 LP 틀기"가 나오고 틀면 재생 패널이 보인다', (tester) async {
    final h = await _open(tester);
    await _tap(tester, 'my_room_lp_bar');
    expect(find.text('LP 선택하기'), findsOneWidget);
    for (final lp in lpCatalog) {
      expect(find.byKey(Key('my_room_lp_${lp.id}')), findsOneWidget);
    }
    expect(find.byKey(const Key('my_room_play_lp')), findsNothing);

    await _tap(tester, 'my_room_lp_lp_03');
    expect(find.byKey(const Key('my_room_play_lp')), findsOneWidget);
    expect(
      h.audio.stateOf(AudioChannel.music).phase,
      AudioPhase.idle,
      reason: '고르기만 해서는 재생하지 않는다',
    );

    await _tap(tester, 'my_room_play_lp');
    final state = h.audio.stateOf(AudioChannel.music);
    expect(state.phase, AudioPhase.playing);
    expect(state.sourceId, lpCatalog[2].asset);
    expect(find.byKey(const Key('my_room_now_title')), findsOneWidget);
    expect(find.text(lpCatalog[2].title), findsOneWidget);
    expect(find.text('혼자 천천히 들어요'), findsOneWidget);

    await _tap(tester, 'my_room_toggle_play');
    expect(h.audio.stateOf(AudioChannel.music).phase, AudioPhase.paused);
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await _tap(tester, 'my_room_toggle_play');
    expect(h.audio.stateOf(AudioChannel.music).phase, AudioPhase.playing);

    await _tap(tester, 'my_room_choose_lp');
    expect(find.text('LP 선택하기'), findsWidgets);
    await _tap(tester, 'my_room_panel_close');
    expect(find.byKey(const Key('my_room_now_title')), findsOneWidget);
  });

  testWidgets('F05: 자연 소리 칩은 음악과 따로 켜고 다시 누르면 끈다', (tester) async {
    final h = await _open(tester);
    await _tap(tester, 'my_room_nature_stream');
    var nature = h.audio.stateOf(AudioChannel.nature);
    expect(nature.phase, AudioPhase.playing);
    expect(nature.sourceId, natureSounds[2].asset);
    expect(find.text('음악과 따로 켜고 끌 수 있어요'), findsOneWidget);
    expect(h.audio.stateOf(AudioChannel.music).phase, AudioPhase.idle);

    await _tap(tester, 'my_room_nature_bird');
    nature = h.audio.stateOf(AudioChannel.nature);
    expect(nature.sourceId, natureSounds[0].asset, reason: '하나만 켠다');

    await _tap(tester, 'my_room_nature_bird');
    expect(h.audio.stateOf(AudioChannel.nature).phase, AudioPhase.idle);

    await _tap(tester, 'my_room_panel_done');
    expect(find.text('LP를 골라 보세요'), findsOneWidget);
  });

  testWidgets('F06: 개별 볼륨과 모두 음소거', (tester) async {
    final h = await _open(tester);
    await _tap(tester, 'my_room_nature_wind');
    await _tap(tester, 'my_room_open_volume');
    expect(find.text('개별 볼륨'), findsOneWidget);
    expect(find.text('모두 음소거'), findsOneWidget);

    final slider = tester.getCenter(
      find.byKey(const Key('my_room_music_volume')),
    );
    await tester.tapAt(Offset(slider.dx + 80, slider.dy));
    await tester.pump();
    expect(h.audio.stateOf(AudioChannel.music).volume, greaterThan(0.5));

    await _tap(tester, 'my_room_mute');
    expect(h.audio.stateOf(AudioChannel.music).muted, isTrue);
    expect(h.ports[AudioChannel.nature]!.volume, 0);
    await _tap(tester, 'my_room_mute');
    expect(h.audio.stateOf(AudioChannel.music).muted, isFalse);

    await _tap(tester, 'my_room_panel_done');
    expect(find.text('LP를 골라 보세요'), findsOneWidget);
  });

  testWidgets('L03: 재생에 실패하면 안내하고 다시 시도·다른 LP 고르기를 준다', (tester) async {
    final h = await _open(tester);
    h.ports[AudioChannel.music]!.failLoad = true;
    await _tap(tester, 'my_room_lp_bar');
    await _tap(tester, 'my_room_lp_lp_01');
    await _tap(tester, 'my_room_play_lp');
    expect(find.text('소리를 재생하지 못했어요'), findsOneWidget);

    await _tap(tester, 'my_room_error_retry');
    expect(
      find.text('소리를 재생하지 못했어요'),
      findsOneWidget,
      reason: '여전히 실패하면 안내가 남는다',
    );

    h.ports[AudioChannel.music]!.failLoad = false;
    await _tap(tester, 'my_room_error_retry');
    expect(find.text('소리를 재생하지 못했어요'), findsNothing);
    expect(h.audio.stateOf(AudioChannel.music).phase, AudioPhase.playing);

    h.ports[AudioChannel.music]!.failLoad = true;
    await _tap(tester, 'my_room_choose_lp');
    await _tap(tester, 'my_room_lp_lp_02');
    await _tap(tester, 'my_room_play_lp');
    expect(find.text('소리를 재생하지 못했어요'), findsOneWidget);
    await _tap(tester, 'my_room_error_other');
    expect(find.text('소리를 재생하지 못했어요'), findsNothing);
    expect(find.text('LP 선택하기'), findsOneWidget, reason: '목록이 다시 열린다');
  });

  testWidgets('화면이 닫히면 음악과 자연 소리를 멈춘다', (tester) async {
    final h = await _open(tester);
    await _tap(tester, 'my_room_nature_rain');
    await _tap(tester, 'my_room_panel_done');
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump();
    expect(h.audio.stateOf(AudioChannel.nature).phase, AudioPhase.idle);
  });

  testWidgets('화면 잠금·백그라운드에서도 나만의 방 소리는 계속 재생된다', (tester) async {
    final h = await _open(tester);
    await _tap(tester, 'my_room_lp_bar');
    await _tap(tester, 'my_room_lp_lp_03');
    await _tap(tester, 'my_room_play_lp');
    await _tap(tester, 'my_room_nature_rain');
    expect(h.audio.stateOf(AudioChannel.music).phase, AudioPhase.playing);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
      expect(
        h.audio.stateOf(AudioChannel.music).phase,
        AudioPhase.playing,
        reason: '$state 에서도 음악이 이어져야 한다',
      );
      expect(h.audio.stateOf(AudioChannel.nature).phase, AudioPhase.playing);
    }
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(h.audio.stateOf(AudioChannel.music).phase, AudioPhase.playing);
  });

  testWidgets('나만의 방 타이머는 종료 시각을 공유하고 일시정지·취소·이탈 시 해제한다', (tester) async {
    final h = await _open(tester);
    await _tap(tester, 'my_room_timer');
    await tester.pumpAndSettle();
    expect(find.text('휴식 타이머가 꺼져 있어요.'), findsOneWidget);
    await tester.tap(find.text('30분'));
    await tester.pump();
    await tester.ensureVisible(find.text('타이머 시작'));
    await tester.tap(find.text('타이머 시작'));
    await tester.pump();
    expect(h.audio.endsAt, isNotNull);
    await tester.tap(find.text('타이머 일시정지'));
    await tester.pump();
    expect(h.audio.endsAt, isNull);
    await tester.tap(find.text('타이머 재개'));
    await tester.pump();
    expect(h.audio.endsAt, isNotNull);
    await tester.tap(find.text('타이머 취소'));
    await tester.pump();
    expect(h.audio.endsAt, isNull);
    await tester.tap(find.text('타이머 시작'));
    await tester.pump();
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(h.audio.endsAt, isNull);
  });
}
