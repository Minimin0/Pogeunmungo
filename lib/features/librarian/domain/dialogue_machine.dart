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

enum DialogueEventType {
  begin,
  talk,
  quickBook,
  declineToTalk,
  selectFeeling,
  continueToBook,
  anotherBook,
  accept,
  requestSafetyHelp,
  close,
}

class DialogueEvent {
  DialogueEvent(this.type, {this.choiceId, this.text, DateTime? occurredAt})
    : occurredAt = occurredAt ?? DateTime.now().toUtc();

  final DialogueEventType type;
  final String? choiceId;
  final String? text;
  final DateTime occurredAt;
}

class DialogueMachine {
  DialogueState state = DialogueState.greeting;
  String? feelingId;
  String? restGoalId;

  bool apply(DialogueEvent event) {
    if (state == DialogueState.completed) return false;
    if (event.type == DialogueEventType.close) {
      state = DialogueState.completed;
      return true;
    }
    if (state == DialogueState.safetyGuidance) return false;
    if (event.type == DialogueEventType.requestSafetyHelp) {
      state = DialogueState.safetyGuidance;
      feelingId = null;
      restGoalId = null;
      return true;
    }

    final choice = event.choiceId?.trim();
    if ((event.type == DialogueEventType.selectFeeling ||
            (event.type == DialogueEventType.continueToBook &&
                state == DialogueState.clarification)) &&
        (choice == null || choice.isEmpty)) {
      return false;
    }
    final next = switch ((state, event.type)) {
      (DialogueState.greeting, DialogueEventType.begin) =>
        DialogueState.purposeSelection,
      (DialogueState.purposeSelection, DialogueEventType.talk) =>
        DialogueState.emotionInput,
      (DialogueState.purposeSelection, DialogueEventType.quickBook) =>
        DialogueState.clarification,
      (DialogueState.purposeSelection, DialogueEventType.declineToTalk) =>
        DialogueState.clarification,
      (DialogueState.emotionInput, DialogueEventType.selectFeeling) =>
        DialogueState.clarification,
      (DialogueState.emotionInput, DialogueEventType.declineToTalk) =>
        DialogueState.clarification,
      (DialogueState.clarification, DialogueEventType.continueToBook) =>
        DialogueState.recommendation,
      (DialogueState.recommendation, DialogueEventType.anotherBook) =>
        DialogueState.retry,
      (DialogueState.retry, DialogueEventType.continueToBook) =>
        DialogueState.recommendation,
      (DialogueState.recommendation, DialogueEventType.accept) =>
        DialogueState.completed,
      _ => null,
    };
    if (next == null) return false;
    if (event.type == DialogueEventType.selectFeeling) feelingId = choice;
    if (event.type == DialogueEventType.continueToBook && choice != null) {
      restGoalId = choice;
    }
    state = next;
    return true;
  }
}
