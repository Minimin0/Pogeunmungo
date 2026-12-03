import 'dart:async';

import 'package:flutter/material.dart';

import '../../../shared/app_button.dart';
import '../../../shared/messages/messages_ko.dart';
import '../../../shared/result/result.dart';
import '../data/memory_conversation_records.dart';
import '../domain/conversation_message.dart';
import '../domain/dialogue_machine.dart';
import 'librarian_view_model.dart';

class LibrarianPage extends StatefulWidget {
  const LibrarianPage({
    required this.feelingOptions,
    required this.restGoalOptions,
    required this.onRecommendationRequested,
    required this.playSpeech,
    required this.stopSpeech,
    this.librarianAsset,
    this.onClose,
    this.onSaveConversation,
    this.consentChanges,
    this.consentConfirmed,
    super.key,
  });

  final Map<String, String> feelingOptions;
  final Map<String, String> restGoalOptions;
  final void Function(String? feelingId, String? restGoalId)
  onRecommendationRequested;
  final Future<void> Function() playSpeech;
  final Future<void> Function() stopSpeech;
  final String? librarianAsset;
  final VoidCallback? onClose;
  final Future<Result<SavedConversation>> Function(List<ConversationMessage>)?
  onSaveConversation;
  final Stream<bool>? consentChanges;
  final bool Function()? consentConfirmed;

  @override
  State<LibrarianPage> createState() => _LibrarianPageState();
}

class _LibrarianPageState extends State<LibrarianPage> {
  static const _sadAsset =
      'assets/images/characters/animation/frames/mongle/expression_sad/00.png';
  late final LibrarianViewModel model;
  final List<ConversationMessage> _transcript = [];
  bool _saveable = true;
  bool _saving = false;
  bool _saved = false;
  bool _consentReady = false;
  bool _imagesPreloaded = false;
  StreamSubscription<bool>? _consentSubscription;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    model = LibrarianViewModel(
      playSpeech: widget.playSpeech,
      stopSpeech: widget.stopSpeech,
    );
    _consentReady =
        widget.consentConfirmed?.call() ?? widget.onSaveConversation != null;
    _consentSubscription = widget.consentChanges?.listen((allowed) {
      if (mounted) setState(() => _consentReady = allowed);
    });
    _transcript.add(
      ConversationMessage(role: 'librarian', content: model.fullText),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_imagesPreloaded) {
      _imagesPreloaded = true;
      if (widget.librarianAsset case final asset?) {
        precacheImage(AssetImage(asset), context);
        precacheImage(const AssetImage(_sadAsset), context);
      }
    }
    model.setReducedMotion(
      MediaQuery.disableAnimationsOf(context) ||
          MediaQuery.accessibleNavigationOf(context),
    );
  }

  @override
  void dispose() {
    model.dispose();
    _consentSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('몽글 사서')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: model,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (widget.librarianAsset != null) ...[
              SizedBox(
                height: 180,
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  child: Image.asset(
                    model.state == DialogueState.safetyGuidance
                        ? _sadAsset
                        : widget.librarianAsset!,
                    key: ValueKey(model.state == DialogueState.safetyGuidance),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Semantics(
              label: model.fullText,
              liveRegion: true,
              child: ExcludeSemantics(child: Text(model.visibleText)),
            ),
            if (model.revealing)
              TextButton(onPressed: model.skip, child: const Text('문장 바로 보기')),
            const SizedBox(height: 24),
            ..._choices(),
            if (model.state != DialogueState.completed &&
                model.state != DialogueState.safetyGuidance)
              TextButton(
                onPressed: () => _choose(DialogueEventType.requestSafetyHelp),
                child: const Text('안전 안내 보기'),
              ),
            if (model.state != DialogueState.completed)
              TextButton(
                onPressed: () => _choose(DialogueEventType.close),
                child: const Text('대화 끝내기'),
              ),
            if (model.audioFailed) const Text('발화음을 재생하지 못했어요. 대화는 계속할 수 있어요.'),
            if (model.state == DialogueState.completed &&
                _saveable &&
                _consentReady &&
                widget.onSaveConversation != null) ...[
              TextButton(
                onPressed: _saving || _saved ? null : _saveConversation,
                child: const Text('이 대화 저장'),
              ),
              if (_saving) const CircularProgressIndicator(),
              if (_saved) const Text('대화가 저장됐어요.'),
              if (_saveError case final error?)
                Semantics(liveRegion: true, child: Text(error)),
            ],
          ],
        ),
      ),
    ),
  );

  Iterable<Widget> _choices() sync* {
    switch (model.state) {
      case DialogueState.greeting:
        yield _button('이야기 시작하기', DialogueEventType.begin);
      case DialogueState.purposeSelection:
        yield _button('이야기 나누기', DialogueEventType.talk);
        yield _button('책 한 권 만나기', DialogueEventType.quickBook);
        yield _button('말하지 않고 쉬기', DialogueEventType.declineToTalk);
      case DialogueState.emotionInput:
        for (final entry in widget.feelingOptions.entries) {
          yield _button(
            entry.value,
            DialogueEventType.selectFeeling,
            choiceId: entry.key,
          );
        }
        yield _button('기분은 말하지 않을래요', DialogueEventType.declineToTalk);
      case DialogueState.clarification:
        for (final entry in widget.restGoalOptions.entries) {
          yield _button(
            entry.value,
            DialogueEventType.continueToBook,
            choiceId: entry.key,
          );
        }
      case DialogueState.recommendation || DialogueState.retry:
        break;
      case DialogueState.safetyGuidance || DialogueState.completed:
        yield AppButton(label: '서점으로 돌아가기', onPressed: _close);
    }
  }

  Widget _button(String label, DialogueEventType type, {String? choiceId}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AppButton(
          label: label,
          onPressed: () => _choose(type, choiceId: choiceId, label: label),
        ),
      );

  void _choose(DialogueEventType type, {String? choiceId, String? label}) {
    if (!model.choose(DialogueEvent(type, choiceId: choiceId))) return;
    if (type == DialogueEventType.requestSafetyHelp) {
      _saveable = false;
      _transcript.clear();
    } else if (_saveable) {
      if (label != null) {
        _transcript.add(ConversationMessage(role: 'user', content: label));
      }
      _transcript.add(
        ConversationMessage(role: 'librarian', content: model.fullText),
      );
    }
    if (model.state == DialogueState.recommendation) {
      widget.onRecommendationRequested(
        model.machine.feelingId,
        model.machine.restGoalId,
      );
    }
  }

  Future<void> _saveConversation() async {
    if (_saving || _saved || !_saveable) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final result = await widget.onSaveConversation!(
        List.unmodifiable(_transcript),
      );
      if (!mounted) return;
      setState(() {
        _saved = result.isSuccess;
        if (result.failureOrNull case final failure?) {
          _saveError = messageFor(failure.messageKey);
        }
      });
    } catch (_) {
      if (mounted) setState(() => _saveError = messageFor('error.unknown'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _close() {
    if (widget.onClose case final close?) {
      close();
    } else {
      unawaited(Navigator.of(context).maybePop());
    }
  }
}
