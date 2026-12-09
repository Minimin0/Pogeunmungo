import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/app_button.dart';
import '../../../shared/messages/messages_ko.dart';
import '../../../shared/result/result.dart';
import '../data/memory_conversation_records.dart';
import '../domain/conversation_message.dart';
import '../domain/dialogue_machine.dart';
import 'librarian_view_model.dart';
import 'mongle_animation.dart';

class LibrarianPage extends StatefulWidget {
  const LibrarianPage({
    required this.feelingOptions,
    required this.restGoalOptions,
    required this.genreOptions,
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
  final Map<String, String> genreOptions;
  final void Function(String? feelingId, String? restGoalId, String? genreId)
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
  late final LibrarianViewModel model;
  final List<ConversationMessage> _transcript = [];
  bool _saveable = true;
  bool _saving = false;
  bool _saved = false;
  bool _consentReady = false;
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
    body: LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: -constraints.maxHeight * 0.08,
            child: const Image(
              image: AssetImage('assets/guest_journey/shop_empty.png'),
              fit: BoxFit.fitWidth,
            ),
          ),
          if (widget.librarianAsset != null)
            Positioned(
              left: 24,
              right: 24,
              top: constraints.maxHeight * 0.13,
              height: constraints.maxHeight * 0.43,
              child: ListenableBuilder(
                listenable: model,
                builder: (context, _) => MongleAnimation(
                  state: model.state,
                  revealing: model.revealing,
                  reducedMotion: model.reducedMotion,
                  fallbackAsset: widget.librarianAsset!,
                ),
              ),
            ),
          if (widget.librarianAsset != null)
            Positioned(
              left: 0,
              right: 0,
              top: constraints.maxHeight * 0.395,
              height: constraints.maxHeight * 0.18,
              child: Image.asset(
                'assets/guest_journey/counter_labeled.png',
                fit: BoxFit.contain,
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: -10,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: '대화 닫기',
                      onPressed: _close,
                      icon: const Icon(Icons.close),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        minimumSize: const Size(48, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.ink,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '몽글과 이야기',
                              style: TextStyle(
                                color: AppColors.surface,
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '편한 만큼만 이야기해요',
                              style: TextStyle(
                                color: AppColors.line,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: model,
                      builder: (context, _) => IconButton.filledTonal(
                        tooltip: '안전 안내',
                        onPressed:
                            model.state == DialogueState.completed ||
                                model.state == DialogueState.safetyGuidance
                            ? null
                            : () =>
                                  _choose(DialogueEventType.requestSafetyHelp),
                        icon: const Icon(Icons.help_outline),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surface,
                          minimumSize: const Size(48, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: constraints.maxHeight * 0.475,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SafeArea(
                top: false,
                child: ListenableBuilder(
                  listenable: model,
                  builder: (context, _) => ListView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '몽글 사서',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Text(
                            _saved ? '저장됨' : '저장 안 함',
                            style: const TextStyle(color: AppColors.walnut),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        label: model.fullText,
                        liveRegion: true,
                        child: ExcludeSemantics(
                          child: Text(
                            model.visibleText,
                            key: const Key('librarian_visible_text'),
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ),
                      if (model.state == DialogueState.purposeSelection) ...[
                        const SizedBox(height: 8),
                        const Text(
                          '지금의 마음을 편한 방식으로 전해 주세요.',
                          style: TextStyle(color: AppColors.walnut),
                        ),
                      ],
                      if (model.revealing)
                        TextButton(
                          onPressed: model.skip,
                          child: const Text('문장 바로 보기'),
                        ),
                      const SizedBox(height: 20),
                      ..._choices(),
                      if (model.state != DialogueState.completed &&
                          model.state != DialogueState.safetyGuidance)
                        TextButton(
                          onPressed: () =>
                              _choose(DialogueEventType.requestSafetyHelp),
                          child: const Text('안전 안내 보기'),
                        ),
                      if (model.state != DialogueState.completed)
                        TextButton(
                          onPressed: () => _choose(DialogueEventType.close),
                          child: const Text('대화 끝내기'),
                        ),
                      if (model.audioFailed)
                        const Text('발화음을 재생하지 못했어요. 대화는 계속할 수 있어요.'),
                      if (model.state == DialogueState.completed &&
                          _saveable &&
                          _consentReady &&
                          widget.onSaveConversation != null) ...[
                        TextButton(
                          onPressed: _saving || _saved
                              ? null
                              : _saveConversation,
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
            ),
          ),
        ],
      ),
    ),
  );

  Iterable<Widget> _choices() sync* {
    switch (model.state) {
      case DialogueState.greeting:
        yield _button('이야기 시작하기', DialogueEventType.begin, primary: true);
      case DialogueState.purposeSelection:
        yield _button('이야기 나누기', DialogueEventType.talk, primary: true);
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
      case DialogueState.genreSelection:
        yield _button('상관없어요', DialogueEventType.selectGenre);
        for (final entry in widget.genreOptions.entries) {
          yield _button(
            entry.value,
            DialogueEventType.selectGenre,
            choiceId: entry.key,
          );
        }
      case DialogueState.recommendation || DialogueState.retry:
        break;
      case DialogueState.safetyGuidance || DialogueState.completed:
        yield AppButton(label: '서점으로 돌아가기', onPressed: _close);
    }
  }

  Widget _button(
    String label,
    DialogueEventType type, {
    String? choiceId,
    bool primary = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: FilledButton.icon(
      onPressed: () => _choose(type, choiceId: choiceId, label: label),
      icon: Icon(switch (type) {
        DialogueEventType.begin ||
        DialogueEventType.talk => Icons.chat_bubble_outline,
        DialogueEventType.quickBook => Icons.menu_book_outlined,
        DialogueEventType.declineToTalk => Icons.weekend_outlined,
        _ => Icons.arrow_forward,
      }),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: primary ? AppColors.apricot : AppColors.surface,
        foregroundColor: AppColors.ink,
        minimumSize: const Size(double.infinity, 48),
        side: primary ? null : const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );

  void _choose(DialogueEventType type, {String? choiceId, String? label}) {
    if (!model.choose(DialogueEvent(type, choiceId: choiceId))) return;
    if (type == DialogueEventType.requestSafetyHelp) {
      _saveable = false;
      _transcript.clear();
    } else if (_saveable) {
      if (label != null && type != DialogueEventType.selectGenre) {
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
        model.machine.preferredGenreId,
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
