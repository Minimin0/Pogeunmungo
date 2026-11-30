import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/poc/librarian/dialogue_controller.dart';
import 'package:pogeunmungo/poc/librarian/dialogue_machine.dart';

void main() {
  test('state machine follows choices and rejects unsupported transitions', () {
    final dialogue = DialogueMachine();
    expect(dialogue.choose(DialogueChoice.accept), isFalse);
    expect(dialogue.state, DialogueState.greeting);
    expect(dialogue.choose(DialogueChoice.begin), isTrue);
    expect(dialogue.choose(DialogueChoice.talk), isTrue);
    expect(dialogue.choose(DialogueChoice.tired), isTrue);
    expect(dialogue.choose(DialogueChoice.continueToBook), isTrue);
    expect(dialogue.state, DialogueState.recommendation);
    expect(dialogue.choose(DialogueChoice.anotherBook), isTrue);
    expect(dialogue.state, DialogueState.retry);
    expect(dialogue.choose(DialogueChoice.continueToBook), isTrue);
    expect(dialogue.choose(DialogueChoice.accept), isTrue);
    expect(dialogue.choose(DialogueChoice.begin), isFalse);
  });

  test('safety guidance stops ordinary recommendation flow', () {
    final dialogue = DialogueMachine();
    expect(dialogue.choose(DialogueChoice.safetyHelp), isTrue);
    expect(dialogue.state, DialogueState.safetyGuidance);
    expect(dialogue.choose(DialogueChoice.quickBook), isFalse);
    expect(dialogue.choose(DialogueChoice.close), isTrue);
  });

  testWidgets('fast tap reveals text before advancing and stops speech', (
    tester,
  ) async {
    var speech = 0;
    var stops = 0;
    final controller = DialogueController(
      playSpeech: () async => speech++,
      stopSpeech: () async => stops++,
      playPage: () async {},
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(speech, greaterThan(0));
    expect(controller.choose(DialogueChoice.begin), isFalse);
    expect(controller.state, DialogueState.greeting);
    expect(controller.revealing, isFalse);
    expect(
      controller.visibleText,
      DialogueController.lines[DialogueState.greeting],
    );
    expect(stops, greaterThan(0));
    expect(controller.choose(DialogueChoice.begin), isTrue);
    expect(controller.state, DialogueState.purposeSelection);
    controller.dispose();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets(
    'mute and reduced motion suppress speech, page effect stays optional',
    (tester) async {
      var speech = 0;
      var pages = 0;
      final controller = DialogueController(
        playSpeech: () async => speech++,
        stopSpeech: () async {},
        playPage: () async => pages++,
        reducedMotion: true,
      );
      controller.setMuted(true);
      expect(controller.revealing, isFalse);
      controller.choose(DialogueChoice.begin);
      controller.choose(DialogueChoice.quickBook);
      expect(controller.state, DialogueState.recommendation);
      expect(pages, 0);
      expect(speech, 0);
      controller.dispose();
      await tester.pump(const Duration(milliseconds: 100));
    },
  );

  testWidgets('safety choice interrupts typing immediately', (tester) async {
    var stops = 0;
    final controller = DialogueController(
      playSpeech: () async {},
      stopSpeech: () async => stops++,
      playPage: () async {},
    );
    expect(controller.revealing, isTrue);
    expect(controller.choose(DialogueChoice.safetyHelp), isTrue);
    expect(controller.state, DialogueState.safetyGuidance);
    expect(stops, greaterThan(0));
    controller.dispose();
    await tester.pump();
  });

  test('page effect follows recommendation and retry once each', () {
    var pages = 0;
    final controller = DialogueController(
      playSpeech: () async {},
      stopSpeech: () async {},
      playPage: () async => pages++,
      reducedMotion: true,
    );
    controller.choose(DialogueChoice.begin);
    controller.choose(DialogueChoice.quickBook);
    expect(pages, 1);
    expect(controller.choose(DialogueChoice.quickBook), isFalse);
    expect(pages, 1);
    controller.choose(DialogueChoice.anotherBook);
    expect(pages, 2);
    controller.dispose();
  });
}
