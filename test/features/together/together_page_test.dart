import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/audio/domain/audio_controller.dart';
import 'package:pogeunmungo/features/together/domain/together_room.dart';
import 'package:pogeunmungo/features/together/presentation/together_page.dart';

import '../audio/audio_controller_test.dart' show FakeAudioPort;

Future<AudioController> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final ports = {for (final c in AudioChannel.values) c: FakeAudioPort()};
  final audio = AudioController(ports);
  await tester.pumpWidget(
    MaterialApp(
      home: TogetherPage(audio: audio, nickname: '느린 발걸음'),
    ),
  );
  return audio;
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  final track = const LocalTogetherRoomSource().track;

  testWidgets('G01: 입장 시트는 안내만 보이고 소리는 아직 나지 않는다', (tester) async {
    final audio = await _open(tester);
    expect(find.text('함께 듣는 방'), findsOneWidget);
    expect(find.text('24명이 함께 듣는 중'), findsOneWidget);
    expect(find.text('닉네임만 보여요'), findsOneWidget);
    expect(find.text('대화는 저장되지 않아요'), findsOneWidget);
    expect(find.byKey(const Key('together_heart')), findsNothing);
    expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.idle);
  });

  testWidgets('시연용 표시: 입장 시트·방·참여 인원에서 가상 참여자임을 알린다', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('together_demo_notice')), findsOneWidget);
    expect(find.textContaining('가상'), findsWidgets);
    await _tap(tester, 'together_enter');
    expect(find.byKey(const Key('together_demo_badge')), findsOneWidget);
    expect(find.text('시연용'), findsOneWidget);
    await _tap(tester, 'together_roster_open');
    expect(
      find.byKey(const Key('together_roster_demo_notice')),
      findsOneWidget,
    );
  });

  testWidgets('G02: 입장하면 같은 음악이 나오고 하단 바가 보인다', (tester) async {
    final audio = await _open(tester);
    await _tap(tester, 'together_enter');
    expect(find.byKey(const Key('together_entry')), findsNothing);
    expect(find.text('지금 24명이 함께 듣고 있어요'), findsOneWidget);
    expect(find.textContaining(track.title), findsOneWidget);
    expect(audio.stateOf(AudioChannel.music).sourceId, track.asset);
    expect(find.text('참여 인원'), findsOneWidget);
    expect(find.text('양털 하트'), findsOneWidget);
    expect(find.text('끄덕끄덕'), findsOneWidget);
    expect(find.byKey(const Key('together_me_tag')), findsOneWidget);

    await _tap(tester, 'together_sound');
    expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.idle);
    await _tap(tester, 'together_sound');
    expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.playing);
  });

  testWidgets('G03: 참여 인원 시트에 나만 "나" 표시가 붙는다', (tester) async {
    await _open(tester);
    await _tap(tester, 'together_enter');
    await _tap(tester, 'together_roster_open');
    expect(find.text('함께 듣는 사람들'), findsOneWidget);
    expect(find.text('느린 발걸음'), findsOneWidget);
    expect(find.text('나'), findsOneWidget);
    expect(find.text('포근한 책갈피'), findsOneWidget);
    await _tap(tester, 'together_roster_close');
    expect(find.byKey(const Key('together_roster')), findsNothing);
  });

  testWidgets('G04: 하트를 누를 때마다 내가 누른 개수가 하나씩 늘어난다', (tester) async {
    await _open(tester);
    await _tap(tester, 'together_enter');
    expect(find.byKey(const Key('together_reaction')), findsNothing);
    await _tap(tester, 'together_heart');
    expect(find.text('양털 하트 1개를 눌렀어요'), findsOneWidget);
    await _tap(tester, 'together_heart');
    expect(find.text('양털 하트 2개를 눌렀어요'), findsOneWidget);
  });

  testWidgets('하트는 누를 때마다 내 캐릭터 머리 위에 하나씩 뜬다', (tester) async {
    await _open(tester);
    await _tap(tester, 'together_enter');
    expect(find.byKey(const Key('together_heart_1')), findsNothing);
    final me = tester.getCenter(find.byKey(const Key('together_me_character')));
    await tester.tap(find.byKey(const Key('together_heart')));
    await tester.pump(const Duration(milliseconds: 100));
    final first = tester.getCenter(find.byKey(const Key('together_heart_1')));
    expect(first.dy, lessThan(me.dy), reason: '머리 위');
    expect((first.dx - me.dx).abs(), lessThan(40), reason: '내 캐릭터 위');
    await tester.tap(find.byKey(const Key('together_heart')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('together_heart_2')), findsOneWidget);
    expect(find.byKey(const Key('together_heart_1')), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('G05: 끄덕이면 캐릭터는 가만히 있고 머리 옆에 표시만 깜빡인다', (tester) async {
    await _open(tester);
    await _tap(tester, 'together_enter');
    final me = find.descendant(
      of: find.byKey(const Key('together_me_character')),
      matching: find.byType(Image),
    );
    final before = tester.getTopLeft(me);
    expect(find.byKey(const Key('together_nod_marks')), findsNothing);
    await tester.tap(find.byKey(const Key('together_nod')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('together_nod_marks')), findsOneWidget);
    expect(tester.getTopLeft(me), before, reason: '캐릭터 몸은 움직이지 않는다');
    await tester.tap(find.byKey(const Key('together_nod')));
    await tester.pump();
    expect(find.byKey(const Key('together_nod_marks')), findsNothing);
  });

  testWidgets('캐릭터끼리 겹치지 않는다', (tester) async {
    await _open(tester);
    await _tap(tester, 'together_enter');
    final rects = tester
        .widgetList<Image>(find.byType(Image))
        .where(
          (i) =>
              i.image is AssetImage &&
              (i.image as AssetImage).assetName.contains('_up.png'),
        )
        .map((i) => tester.getRect(find.byWidget(i)))
        .toList();
    expect(rects, hasLength(24));
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(
          (rects[i].top - rects[j].top).abs() < 1 &&
              rects[i].intersect(rects[j]).width > 0.5,
          isFalse,
          reason: '$i와 $j가 겹침: ${rects[i]} ${rects[j]}',
        );
      }
    }
    final bar = tester.getRect(find.text('양털 하트')).top;
    expect(rects.every((r) => r.bottom <= bar), isTrue, reason: '하단 바 위');
  });

  testWidgets('군중은 모두 창을 향한 뒷모습이다', (tester) async {
    await _open(tester);
    await _tap(tester, 'together_enter');
    final names = tester
        .widgetList<Image>(find.byType(Image))
        .map((i) => i.image)
        .whereType<AssetImage>()
        .map((a) => a.assetName)
        .where((n) => n.contains('/visitors/'));
    expect(names, isNotEmpty);
    expect(names.every((n) => n.endsWith('_up.png')), isTrue);
  });

  testWidgets('G05: 끄덕이면 5명, 다시 누르면 4명', (tester) async {
    await _open(tester);
    await _tap(tester, 'together_enter');
    await _tap(tester, 'together_nod');
    expect(find.text('5명이 끄덕이고 있어요'), findsOneWidget);
    await _tap(tester, 'together_nod');
    expect(find.text('4명이 끄덕이고 있어요'), findsOneWidget);
  });

  testWidgets('화면을 닫으면 음악을 멈춘다', (tester) async {
    final audio = await _open(tester);
    await _tap(tester, 'together_enter');
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump();
    expect(audio.stateOf(AudioChannel.music).phase, AudioPhase.idle);
  });
}
