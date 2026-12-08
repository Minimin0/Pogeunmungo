import 'dart:async';

import 'package:flutter/widgets.dart';

import '../domain/dialogue_machine.dart';

class LibrarianViewModel extends ChangeNotifier {
  LibrarianViewModel({
    required this.playSpeech,
    required this.stopSpeech,
    this.reducedMotion = false,
  }) {
    _showLine();
  }

  final Future<void> Function() playSpeech;
  final Future<void> Function() stopSpeech;
  final DialogueMachine machine = DialogueMachine();
  bool reducedMotion;
  bool muted = false;
  bool audioFailed = false;
  String visibleText = '';
  Timer? _timer;
  bool _disposed = false;

  DialogueState get state => machine.state;
  bool get revealing => _timer != null;
  String get fullText => switch (state) {
    DialogueState.greeting => '안녕하세요. 편하게 둘러보셔도 좋아요.',
    DialogueState.purposeSelection => '어서 오세요,\n오늘은 어떻게 보내고 싶나요?',
    DialogueState.emotionInput => '지금 기분을 골라도 좋고, 말하지 않아도 괜찮아요.',
    DialogueState.clarification => '오늘은 어떤 쉼을 원하세요?',
    DialogueState.genreSelection => '마음이 가는 책 종류가 있나요? 정하지 않아도 괜찮아요.',
    DialogueState.recommendation => '어울리는 책 한 권을 찾아볼게요.',
    DialogueState.retry => '다른 책을 찾아볼게요.',
    DialogueState.safetyGuidance => '지금 안전이 걱정된다면 가까운 사람이나 지역의 긴급 지원에 연락해 주세요.',
    DialogueState.completed => '언제든 다시 들러 주세요.',
  };

  bool choose(DialogueEvent event) {
    if (_disposed) return false;
    if (revealing &&
        event.type != DialogueEventType.requestSafetyHelp &&
        event.type != DialogueEventType.close) {
      skip();
      return false;
    }
    if (!machine.apply(event)) return false;
    _cancelReveal();
    unawaited(_runAudio(stopSpeech));
    _showLine();
    return true;
  }

  void skip() {
    if (!revealing) return;
    _cancelReveal();
    visibleText = fullText;
    unawaited(_runAudio(stopSpeech));
    notifyListeners();
  }

  void setMuted(bool value) {
    muted = value;
    if (value) unawaited(_runAudio(stopSpeech));
    notifyListeners();
  }

  void setReducedMotion(bool value) {
    reducedMotion = value;
    if (value) skip();
    notifyListeners();
  }

  void _showLine() {
    _cancelReveal();
    if (reducedMotion) {
      visibleText = fullText;
      notifyListeners();
      return;
    }
    final characters = fullText.characters.toList();
    var index = 0;
    visibleText = '';
    notifyListeners();
    _timer = Timer.periodic(const Duration(milliseconds: 45), (timer) {
      index++;
      visibleText = characters.take(index).join();
      if (!muted && index % 3 == 0 && characters[index - 1].trim().isNotEmpty) {
        unawaited(_runAudio(playSpeech));
      }
      if (index == characters.length) _cancelReveal();
      notifyListeners();
    });
  }

  void _cancelReveal() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _runAudio(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      audioFailed = true;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelReveal();
    unawaited(_runAudio(stopSpeech));
    super.dispose();
  }
}
