import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/librarian/domain/dialogue_machine.dart';
import 'package:pogeunmungo/features/librarian/presentation/librarian_view_model.dart';

void main() {
  testWidgets('Korean reveal skips first tap and safety interrupts speech', (
    tester,
  ) async {
    var stopped = 0;
    final model = LibrarianViewModel(
      playSpeech: () async {},
      stopSpeech: () async => stopped++,
    );
    await tester.pump(const Duration(milliseconds: 45));
    expect(model.visibleText, '안');
    expect(model.choose(DialogueEvent(DialogueEventType.begin)), isFalse);
    expect(model.visibleText, model.fullText);
    expect(model.choose(DialogueEvent(DialogueEventType.begin)), isTrue);
    expect(
      model.choose(DialogueEvent(DialogueEventType.requestSafetyHelp)),
      isTrue,
    );
    await tester.pump();
    expect(model.state, DialogueState.safetyGuidance);
    expect(stopped, greaterThan(0));
    model.dispose();
  });

  testWidgets('reduced motion and audio failure keep dialogue usable', (
    tester,
  ) async {
    final model = LibrarianViewModel(
      playSpeech: () async => throw StateError('synthetic audio failure'),
      stopSpeech: () async {},
      reducedMotion: true,
    );
    expect(model.visibleText, model.fullText);
    expect(model.choose(DialogueEvent(DialogueEventType.begin)), isTrue);
    expect(model.visibleText, model.fullText);
    model.setReducedMotion(false);
    model.choose(DialogueEvent(DialogueEventType.talk));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 45));
    }
    expect(model.audioFailed, isTrue);
    expect(model.state, DialogueState.emotionInput);
    model.dispose();
  });

  testWidgets('genre question fully reveals and stops updating', (
    tester,
  ) async {
    final model = LibrarianViewModel(
      playSpeech: () async {},
      stopSpeech: () async {},
    );
    model.skip();
    model.choose(DialogueEvent(DialogueEventType.begin));
    model.skip();
    model.choose(DialogueEvent(DialogueEventType.talk));
    model.skip();
    model.choose(
      DialogueEvent(DialogueEventType.selectFeeling, choiceId: 'tired_day'),
    );
    model.skip();
    model.choose(
      DialogueEvent(DialogueEventType.continueToBook, choiceId: 'comfort'),
    );
    expect(model.state, DialogueState.genreSelection);
    for (var i = 0; i < model.fullText.length; i++) {
      await tester.pump(const Duration(milliseconds: 45));
    }
    expect(model.visibleText, model.fullText);
    expect(model.revealing, isFalse);
    model.skip();
    await tester.pump(const Duration(milliseconds: 500));
    expect(model.visibleText, model.fullText);
    model.dispose();
  });
}
