import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/catalog/book.dart';
import '../../../shared/result/domain_failure.dart';
import '../../catalog/domain/catalog_repository.dart';

typedef RecommendationBuilder = Widget Function(
  BuildContext context,
  List<Book> books,
  String version,
);

/// 추천 화면이 쓸 도서를 앱 공용 [CatalogRepository]에서 읽어 넘긴다.
///
/// 추천·검색·책 카드·책장이 같은 카탈로그와 `catalogVersion`을 쓰게 하는 입구다.
/// 공개 도서가 없으면 합성 도서로 대체하지 않고 빈 상태를 안내한다.
class RecommendationCatalogGate extends StatefulWidget {
  const RecommendationCatalogGate({
    required this.catalog,
    required this.builder,
    required this.onReturnToShop,
    super.key,
  });

  final CatalogRepository catalog;
  final RecommendationBuilder builder;
  final VoidCallback onReturnToShop;

  @override
  State<RecommendationCatalogGate> createState() =>
      _RecommendationCatalogGateState();
}

class _Loaded {
  const _Loaded(this.books, this.version);
  final List<Book> books;
  final String version;
}

class _RecommendationCatalogGateState extends State<RecommendationCatalogGate> {
  _Loaded? _loaded;
  DomainFailure? _failure;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failure = null;
    });
    final version = await widget.catalog.catalogVersion();
    final books = await widget.catalog.list();
    if (!mounted) return;
    setState(() {
      _loading = false;
      final failure = version.failureOrNull ?? books.failureOrNull;
      if (failure != null) {
        _failure = failure;
        _loaded = null;
      } else {
        _loaded = _Loaded(books.valueOrNull!, version.valueOrNull!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final loaded = _loaded;
    if (!_loading && _failure == null && loaded != null) {
      if (loaded.books.isNotEmpty) {
        return widget.builder(context, loaded.books, loaded.version);
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('도서 추천')),
      body: SafeArea(child: _body(loaded)),
    );
  }

  Widget _body(_Loaded? loaded) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          key: Key('recommendation_catalog_loading'),
          semanticsLabel: '책 목록을 불러오는 중',
        ),
      );
    }
    if (_failure case final failure?) {
      return _Message(
        key: const Key('recommendation_catalog_error'),
        text: '책 목록을 불러오지 못했어요',
        action: failure.retryable
            ? FilledButton(
                key: const Key('recommendation_catalog_retry'),
                onPressed: _load,
                child: const Text('다시 시도'),
              )
            : null,
      );
    }
    return _Message(
      key: const Key('recommendation_catalog_empty'),
      text: '아직 추천할 책이 준비되지 않았어요',
      detail: '검수가 끝난 책부터 차례로 만나볼 수 있어요.',
      action: FilledButton(
        key: const Key('recommendation_catalog_back'),
        onPressed: widget.onReturnToShop,
        child: const Text('서점으로 돌아가기'),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.detail, this.action, super.key});

  final String text;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.large),
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (detail != null) ...[
              const SizedBox(height: AppSpacing.small),
              Text(detail!, textAlign: TextAlign.center),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.large),
              action!,
            ],
          ],
        ),
      ),
    ),
  );
}
