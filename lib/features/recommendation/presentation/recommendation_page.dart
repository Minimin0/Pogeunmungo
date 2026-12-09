import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/route_args.dart';
import '../../../app/theme.dart';
import '../../../shared/assets/app_assets.dart';
import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/taxonomy.dart';
import '../../../shared/messages/messages_ko.dart';
import '../../../shared/result/domain_failure.dart';
import '../domain/recommendation_engine.dart';
import '../data/memory_recommendation_history.dart';
import '../../../shared/audio/sfx_id.dart';
import '../../../shared/audio/sfx_scope.dart';
import 'another_book_request.dart';

class RecommendationPage extends StatefulWidget {
  const RecommendationPage({
    required this.books,
    required this.catalogVersion,
    required this.theme,
    required this.restGoal,
    this.preferredGenre,
    required this.onRest,
    required this.onReturnToShop,
    this.history,
    this.onOpenBookCard,
    this.anotherBook,
    super.key,
  });

  final List<Book> books;
  final String catalogVersion;
  final EmotionTheme? theme;
  final RestGoal? restGoal;
  final String? preferredGenre;
  final VoidCallback onRest;
  final VoidCallback onReturnToShop;
  final RecommendationHistory? history;

  /// 추천한 책의 책 카드(D01)를 연다. 없으면 버튼을 보이지 않는다.
  final ValueChanged<BookCardArgs>? onOpenBookCard;

  /// 책 카드에서 다른 책을 요청받는 신호. 오면 ["다른 책 보기"]와 같게 동작한다.
  final AnotherBookRequest? anotherBook;

  @override
  State<RecommendationPage> createState() => _RecommendationPageState();
}

class _RecommendationPageState extends State<RecommendationPage> {
  final _engine = const RecommendationEngine();
  final _excluded = <String>{};
  BookCardArgs? _card;
  DomainErrorCode? _failure;
  String? _requestId;
  Future<void>? _offerPending;
  bool _accepted = false;
  bool _responding = false;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    widget.anotherBook?.addListener(_another);
    _select();
  }

  @override
  void dispose() {
    widget.anotherBook?.removeListener(_another);
    super.dispose();
  }

  @override
  void didUpdateWidget(RecommendationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.anotherBook != widget.anotherBook) {
      oldWidget.anotherBook?.removeListener(_another);
      widget.anotherBook?.addListener(_another);
    }
    if (oldWidget.catalogVersion != widget.catalogVersion ||
        oldWidget.books != widget.books ||
        oldWidget.theme != widget.theme ||
        oldWidget.restGoal != widget.restGoal ||
        oldWidget.preferredGenre != widget.preferredGenre) {
      _excluded.clear();
      _select();
    }
  }

  void _select() {
    _card = null;
    _failure = null;
    _accepted = false;
    _requestId = null;
    _offerPending = null;
    _actionError = null;
    final result = _engine.recommend(
      books: widget.books,
      catalogVersion: widget.catalogVersion,
      theme: widget.theme,
      restGoal: widget.restGoal,
      preferredGenre: widget.preferredGenre,
      excludedBookIds: _excluded,
    );
    final selected = result.valueOrNull;
    if (result.failureOrNull case final failure?) {
      _failure = failure.code;
      return;
    }
    if (selected == null) return;
    final args = BookCardArgs.forRecommendation(
      book: selected.book,
      currentCatalogVersion: widget.catalogVersion,
      theme: widget.theme,
      restGoal: widget.restGoal,
    );
    if (args.failureOrNull != null ||
        args.valueOrNull?.reason?.text != selected.reason.text ||
        args.valueOrNull?.reason?.source != selected.reason.source) {
      _failure = DomainErrorCode.catalogMismatch;
      return;
    }
    _card = args.valueOrNull;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _card == args.valueOrNull) {
        SfxScope.of(context).play(SfxId.cardAppear);
      }
    });
    if (widget.history case final history?) {
      final requestId = newRecommendationRequestId();
      _requestId = requestId;
      _offerPending = history
          .recordOffer(
            book: selected.book,
            catalogVersion: widget.catalogVersion,
            requestId: requestId,
          )
          .then((result) {
            if (!mounted || _requestId != requestId) return;
            if (result.failureOrNull case final failure?) {
              setState(() {
                _card = null;
                _failure = failure.code;
              });
            }
          })
          .catchError((Object _) {
            if (!mounted || _requestId != requestId) return;
            setState(() {
              _card = null;
              _failure = DomainErrorCode.storageFailure;
            });
          });
    }
  }

  Future<void> _another() async {
    final card = _card;
    if (card == null || _responding) return;
    setState(() {
      _responding = true;
      _actionError = null;
    });
    try {
      await _offerPending;
      if (!mounted || _card != card) return;
      if (!_accepted) {
        if (_requestId case final requestId?) {
          final result = await widget.history?.respond(
            requestId,
            RecommendationResponse.declined,
          );
          if (result?.failureOrNull case final failure?) {
            if (mounted) {
              setState(() => _actionError = messageFor(failure.messageKey));
            }
            return;
          }
        }
      }
      if (!mounted) return;
      SfxScope.of(context).play(SfxId.pageTurn);
      setState(() {
        _excluded.add(card.bookId);
        _select();
      });
    } catch (_) {
      if (mounted) {
        setState(() => _actionError = messageFor('error.storageFailure'));
      }
    } finally {
      if (mounted) setState(() => _responding = false);
    }
  }

  Future<void> _accept() async {
    final card = _card;
    if (card == null || _responding || _accepted) return;
    setState(() {
      _responding = true;
      _actionError = null;
    });
    try {
      await _offerPending;
      if (!mounted || _card != card) return;
      if (_requestId case final requestId?) {
        final result = await widget.history?.respond(
          requestId,
          RecommendationResponse.accepted,
        );
        if (result?.failureOrNull case final failure?) {
          if (mounted) {
            setState(() => _actionError = messageFor(failure.messageKey));
          }
          return;
        }
      }
      if (!mounted) return;
      setState(() => _accepted = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('추천을 수락했어요. 개인 책장에는 자동 저장되지 않아요.')),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _actionError = messageFor('error.storageFailure'));
      }
    } finally {
      if (mounted) setState(() => _responding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = _card;
    final book = card == null
        ? null
        : widget.books
              .where((candidate) => candidate.id == card.bookId)
              .firstOrNull;
    final current =
        card?.isCurrentCatalogVersion(widget.catalogVersion) ?? true;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Image.asset(
                      AppAssets.readingCornerBackground,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: AppColors.walnut),
                    ),
                  ),
                  ColoredBox(color: AppColors.deepWood.withValues(alpha: 0.6)),
                ],
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: [
                        Material(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.circular(18),
                          child: IconButton(
                            tooltip: '뒤로 가기',
                            color: AppColors.ink,
                            constraints: const BoxConstraints.tightFor(
                              width: 48,
                              height: 48,
                            ),
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(
                              Icons.chevron_left_rounded,
                              size: 30,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.ink.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Semantics(
                              header: true,
                              child: Text(
                                '도서 추천',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        if (_failure != null || !current) ...[
                          Text(
                            _failure == DomainErrorCode.catalogMismatch ||
                                    !current
                                ? '카탈로그가 바뀌어 추천을 표시할 수 없어요. 서점에서 다시 시작해 주세요.'
                                : messageFor('error.${_failure!.name}'),
                            style: const TextStyle(color: Colors.white),
                          ),
                          if (current &&
                              _failure != DomainErrorCode.catalogMismatch)
                            TextButton(
                              onPressed: () => setState(_select),
                              child: const Text('다시 시도'),
                            ),
                        ] else if (book == null)
                          const Text(
                            '지금 조건에 맞는 책이 없어요. 다른 기분이나 쉼을 골라 주세요.',
                            style: TextStyle(color: Colors.white),
                          )
                        else ...[
                          Card(
                            key: const Key('recommendation_book_card'),
                            color: AppColors.surface,
                            elevation: 3,
                            shadowColor: AppColors.ink.withValues(alpha: 0.2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    book.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          color: AppColors.ink,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  Text(book.author),
                                  const SizedBox(height: 16),
                                  Text(book.summary),
                                  const SizedBox(height: 16),
                                  Text(card!.reasonText!),
                                  if (!card.reasonIsPersonalized)
                                    const Text('이 문구는 기본 도서 소개예요.'),
                                ],
                              ),
                            ),
                          ),
                          if (widget.history != null)
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.apricot,
                                foregroundColor: AppColors.ink,
                                minimumSize: const Size.fromHeight(54),
                              ),
                              onPressed: _accepted || _responding
                                  ? null
                                  : _accept,
                              child: Text(_accepted ? '수락됨' : '이 책 수락하기'),
                            ),
                          if (widget.onOpenBookCard case final open?)
                            OutlinedButton(
                              key: const Key('recommendation_open_card'),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.cream,
                                foregroundColor: AppColors.ink,
                                minimumSize: const Size.fromHeight(52),
                                side: const BorderSide(color: AppColors.walnut),
                              ),
                              onPressed: _responding ? null : () => open(card),
                              child: const Text('책 카드 열기'),
                            ),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _responding ? null : _another,
                            child: const Text('다른 책 보기'),
                          ),
                          if (_actionError case final error?)
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                error,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                        ],
                        const SizedBox(height: 12),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(48),
                            side: const BorderSide(color: Colors.white70),
                          ),
                          onPressed: widget.onRest,
                          child: const Text('휴식 공간으로 가기'),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          onPressed: widget.onReturnToShop,
                          child: const Text('서점으로 돌아가기'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
