import 'package:flutter/material.dart';

import '../../../app/route_args.dart';
import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/taxonomy.dart';
import '../../../shared/result/domain_failure.dart';
import '../domain/recommendation_engine.dart';

class RecommendationPage extends StatefulWidget {
  const RecommendationPage({
    required this.books,
    required this.catalogVersion,
    required this.theme,
    required this.restGoal,
    required this.onRest,
    required this.onReturnToShop,
    super.key,
  });

  final List<Book> books;
  final String catalogVersion;
  final EmotionTheme? theme;
  final RestGoal? restGoal;
  final VoidCallback onRest;
  final VoidCallback onReturnToShop;

  @override
  State<RecommendationPage> createState() => _RecommendationPageState();
}

class _RecommendationPageState extends State<RecommendationPage> {
  final _engine = const RecommendationEngine();
  final _excluded = <String>{};
  BookCardArgs? _card;
  DomainErrorCode? _failure;

  @override
  void initState() {
    super.initState();
    _select();
  }

  @override
  void didUpdateWidget(RecommendationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.catalogVersion != widget.catalogVersion ||
        oldWidget.books != widget.books ||
        oldWidget.theme != widget.theme ||
        oldWidget.restGoal != widget.restGoal) {
      _excluded.clear();
      _select();
    }
  }

  void _select() {
    _card = null;
    _failure = null;
    final result = _engine.recommend(
      books: widget.books,
      catalogVersion: widget.catalogVersion,
      theme: widget.theme,
      restGoal: widget.restGoal,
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
  }

  void _another() {
    final card = _card;
    if (card == null) return;
    setState(() {
      _excluded.add(card.bookId);
      _select();
    });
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
    return Scaffold(
      appBar: AppBar(title: const Text('도서 추천')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (_failure != null || !current)
              const Text('카탈로그가 바뀌어 추천을 표시할 수 없어요. 서점에서 다시 시작해 주세요.')
            else if (book == null)
              const Text('지금 조건에 맞는 책이 없어요. 다른 기분이나 쉼을 골라 주세요.')
            else ...[
              Card(
                key: const Key('recommendation_book_card'),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('개발용 합성 도서'),
                      const SizedBox(height: 16),
                      Text(
                        book.title,
                        style: Theme.of(context).textTheme.headlineSmall,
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
              TextButton(onPressed: _another, child: const Text('다른 책 보기')),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: widget.onRest,
              child: const Text('휴식 공간으로 가기'),
            ),
            TextButton(
              onPressed: widget.onReturnToShop,
              child: const Text('서점으로 돌아가기'),
            ),
          ],
        ),
      ),
    );
  }
}
