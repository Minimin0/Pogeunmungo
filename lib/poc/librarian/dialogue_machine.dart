enum DialogueState {
  greeting,
  purposeSelection,
  emotionInput,
  clarification,
  recommendation,
  retry,
  safetyGuidance,
  completed,
}

enum DialogueChoice {
  begin,
  talk,
  quickBook,
  tired,
  continueToBook,
  anotherBook,
  accept,
  safetyHelp,
  close,
}

class DialogueMachine {
  DialogueState state = DialogueState.greeting;

  bool choose(DialogueChoice choice) {
    if (state == DialogueState.completed) return false;
    if (choice == DialogueChoice.close) {
      state = DialogueState.completed;
      return true;
    }
    if (choice == DialogueChoice.safetyHelp) {
      state = DialogueState.safetyGuidance;
      return true;
    }
    final next = switch ((state, choice)) {
      (DialogueState.greeting, DialogueChoice.begin) =>
        DialogueState.purposeSelection,
      (DialogueState.purposeSelection, DialogueChoice.talk) =>
        DialogueState.emotionInput,
      (DialogueState.purposeSelection, DialogueChoice.quickBook) =>
        DialogueState.recommendation,
      (DialogueState.emotionInput, DialogueChoice.tired) =>
        DialogueState.clarification,
      (DialogueState.clarification, DialogueChoice.continueToBook) =>
        DialogueState.recommendation,
      (DialogueState.recommendation, DialogueChoice.anotherBook) =>
        DialogueState.retry,
      (DialogueState.recommendation, DialogueChoice.accept) =>
        DialogueState.completed,
      (DialogueState.retry, DialogueChoice.continueToBook) =>
        DialogueState.recommendation,
      _ => null,
    };
    if (next == null) return false;
    state = next;
    return true;
  }
}
