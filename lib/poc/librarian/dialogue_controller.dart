import 'dart:async';

import 'package:flutter/foundation.dart';

import 'dialogue_machine.dart';

class DialogueController extends ChangeNotifier {
  DialogueController({
    required this.playSpeech,
    required this.stopSpeech,
    required this.playPage,
    this.reducedMotion = false,
  }) {
    _showLine();
  }

  final Future<void> Function() playSpeech;
  final Future<void> Function() stopSpeech;
  final Future<void> Function() playPage;
  final DialogueMachine machine = DialogueMachine();
  bool reducedMotion;
  bool muted = false;
  Timer? _timer;
  int _index = 0;
  int _pauseTicks = 0;
  String visibleText = '';
  bool _disposed = false;

  bool get revealing => _timer != null;
  DialogueState get state => machine.state;

  static const lines = <DialogueState, String>{
    DialogueState.greeting: '안녕하세요. 편하게 둘러보셔도 좋아요.',
    DialogueState.purposeSelection: '이야기를 나눌까요, 책을 바로 볼까요?',
    DialogueState.emotionInput: '지금의 기분을 선택해 주세요. 답하지 않아도 괜찮아요.',
    DialogueState.clarification: '지친 하루였군요. 책을 살펴볼까요?',
    DialogueState.recommendation: '검증용 추천 단계입니다. 실제 도서는 연결하지 않았어요.',
    DialogueState.retry: '다른 책을 찾는 흐름을 확인해 볼까요?',
    DialogueState.safetyGuidance: '지금 안전이 걱정된다면 가까운 사람이나 지역의 긴급 지원에 연락해 주세요.',
    DialogueState.completed: '언제든 다시 들러 주세요.',
  };

  void _showLine() {
    _timer?.cancel();
    _timer = null;
    _index = 0;
    _pauseTicks = 0;
    final line = lines[state]!;
    if (reducedMotion) {
      visibleText = line;
      notifyListeners();
      return;
    }
    visibleText = '';
    notifyListeners();
    final runes = line.runes.toList();
    _timer = Timer.periodic(const Duration(milliseconds: 45), (timer) {
      if (_pauseTicks > 0) {
        _pauseTicks--;
        return;
      }
      _index++;
      final character = String.fromCharCode(runes[_index - 1]);
      visibleText = String.fromCharCodes(runes.take(_index));
      if (!muted && _index % 3 == 0 && character.trim().isNotEmpty) {
        unawaited(playSpeech());
      }
      if ('.?!'.contains(character)) _pauseTicks = 2;
      if (_index == runes.length) {
        timer.cancel();
        _timer = null;
      }
      notifyListeners();
    });
  }

  void skip() {
    if (_timer == null) return;
    _timer!.cancel();
    _timer = null;
    visibleText = lines[state]!;
    unawaited(stopSpeech());
    notifyListeners();
  }

  bool choose(DialogueChoice choice) {
    if (_disposed) return false;
    if (revealing &&
        choice != DialogueChoice.safetyHelp &&
        choice != DialogueChoice.close) {
      skip();
      return false;
    }
    if (revealing) skip();
    if (!machine.choose(choice)) return false;
    unawaited(stopSpeech());
    if (!muted &&
        (state == DialogueState.recommendation ||
            state == DialogueState.retry)) {
      unawaited(playPage());
    }
    _showLine();
    return true;
  }

  void setMuted(bool value) {
    muted = value;
    if (value) unawaited(stopSpeech());
    notifyListeners();
  }

  void setReducedMotion(bool value) {
    reducedMotion = value;
    if (value) skip();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    unawaited(stopSpeech());
    super.dispose();
  }
}
