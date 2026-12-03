import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/librarian/domain/dialogue_machine.dart';

void main() {
  test(
    'selection flow keeps current choices and rejects invalid transitions',
    () {
      final dialogue = DialogueMachine();
      bool send(DialogueEventType type, {String? choiceId}) =>
          dialogue.apply(DialogueEvent(type, choiceId: choiceId));

      expect(send(DialogueEventType.accept), isFalse);
      expect(send(DialogueEventType.begin), isTrue);
      expect(send(DialogueEventType.talk), isTrue);
      expect(send(DialogueEventType.selectFeeling), isFalse);
      expect(send(DialogueEventType.selectFeeling, choiceId: 'tired'), isFalse);
      expect(
        send(DialogueEventType.selectFeeling, choiceId: 'tired_day'),
        isTrue,
      );
      expect(dialogue.feelingId, 'tired_day');
      expect(send(DialogueEventType.continueToBook), isFalse);
      expect(
        send(DialogueEventType.continueToBook, choiceId: 'comfort'),
        isTrue,
      );
      expect(dialogue.restGoalId, 'comfort');
      expect(dialogue.state, DialogueState.recommendation);
      expect(
        send(DialogueEventType.continueToBook, choiceId: 'comfort'),
        isFalse,
      );
      expect(send(DialogueEventType.anotherBook), isTrue);
      expect(send(DialogueEventType.continueToBook), isTrue);
      expect(send(DialogueEventType.accept), isTrue);
      expect(send(DialogueEventType.begin), isFalse);
      expect(send(DialogueEventType.restart), isTrue);
      expect(dialogue.state, DialogueState.greeting);
      expect(dialogue.feelingId, isNull);
      expect(dialogue.restGoalId, isNull);
    },
  );

  test('decline skips feeling and safety prevents ordinary flow', () {
    final dialogue = DialogueMachine();
    dialogue.apply(DialogueEvent(DialogueEventType.begin));
    expect(
      dialogue.apply(DialogueEvent(DialogueEventType.declineToTalk)),
      isTrue,
    );
    expect(dialogue.feelingId, isNull);
    expect(
      dialogue.apply(
        DialogueEvent(DialogueEventType.continueToBook, choiceId: 'light_rest'),
      ),
      isTrue,
    );
    expect(
      dialogue.apply(DialogueEvent(DialogueEventType.requestSafetyHelp)),
      isTrue,
    );
    expect(dialogue.feelingId, isNull);
    expect(dialogue.restGoalId, isNull);
    expect(
      dialogue.apply(DialogueEvent(DialogueEventType.anotherBook)),
      isFalse,
    );
    expect(dialogue.apply(DialogueEvent(DialogueEventType.close)), isTrue);
    expect(dialogue.apply(DialogueEvent(DialogueEventType.restart)), isTrue);
    expect(dialogue.state, DialogueState.greeting);
  });

  test('invalid rest goal cannot enter recommendation', () {
    final dialogue = DialogueMachine();
    dialogue.apply(DialogueEvent(DialogueEventType.begin));
    dialogue.apply(DialogueEvent(DialogueEventType.quickBook));

    expect(
      dialogue.apply(
        DialogueEvent(DialogueEventType.continueToBook, choiceId: 'unknown'),
      ),
      isFalse,
    );
    expect(dialogue.state, DialogueState.clarification);
    expect(dialogue.restGoalId, isNull);
    expect(dialogue.apply(DialogueEvent(DialogueEventType.restart)), isFalse);
  });
}
