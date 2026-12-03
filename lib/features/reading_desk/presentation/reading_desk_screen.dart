import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/app_button.dart';
import '../../../shared/assets/app_assets.dart';
import '../../../shared/catalog/taxonomy.dart';
import '../../../shared/messages/messages_ko.dart';
import '../../book_card/presentation/book_card_view_model.dart';

/// 열람 책상(D05): 고른 책의 정보를 차분히 보고 책장에 보관하거나 다른 곳으로 간다.
///
/// - 제목·저자·검수된 소개와, 있을 때만 추천 이유를 보인다. 맞춤 이유일 때만
///   "사서의 한 줄", 아니면 "책 소개 한 줄"이다. **책 본문은 제공하지 않으며**
///   공감 수 같은 사회 반응 요소도 없다.
/// - 라우트는 모르고 콜백만 호출한다: [onBack]은 호출한 카드로, [onRequestAnother]는
///   다른 책 탐색으로, [onRest]는 나만의 방으로, [onReturnToShop]은 서점 복귀(B09)로.
/// - [viewModel]은 책 카드와 같은 [BookCardViewModel]이며 호출 측이 소유하고
///   첫 `load()`도 호출 측이 한다.
class ReadingDeskScreen extends StatelessWidget {
  const ReadingDeskScreen({
    required this.viewModel,
    required this.onBack,
    this.onRequestAnother,
    this.onRest,
    this.onReturnToShop,
    super.key,
  });

  final BookCardViewModel viewModel;
  final VoidCallback onBack;
  final VoidCallback? onRequestAnother;
  final VoidCallback? onRest;
  final VoidCallback? onReturnToShop;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const _Backdrop(),
      SafeArea(
        child: ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TopBar(onBack: onBack),
              Expanded(child: _content(context)),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _content(BuildContext context) {
    switch (viewModel.status) {
      case BookCardStatus.loading:
        return const _Loading();
      case BookCardStatus.error:
        return _Failed(viewModel: viewModel);
      case BookCardStatus.ready:
        return _Ready(
          viewModel: viewModel,
          onRequestAnother: onRequestAnother,
          onRest: onRest,
          onReturnToShop: onReturnToShop,
        );
    }
  }
}

/// 승인된 독서 코너 배경을 흐리게 깔고 어둡게 눌러 정보 패널이 돋보이게 한다.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ExcludeSemantics(
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: Image.asset(
            AppAssets.readingCornerBackground,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: AppColors.deepWood),
          ),
        ),
      ),
      ColoredBox(color: AppColors.deepWood.withValues(alpha: 0.45)),
    ],
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.small,
      AppSpacing.small,
      AppSpacing.medium,
      0,
    ),
    child: Row(
      children: [
        TextButton.icon(
          key: const Key('reading_desk_back'),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 48),
            foregroundColor: Colors.white,
          ),
          onPressed: onBack,
          icon: const Icon(Icons.chevron_left_rounded),
          label: const Text('일어나기'),
        ),
        const SizedBox(width: AppSpacing.small),
        Expanded(
          child: Semantics(
            header: true,
            child: const Text(
              '열람 책상 · 독서 모드',
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: '열람 책상을 준비하는 중',
      child: const ExcludeSemantics(
        child: CircularProgressIndicator(
          key: Key('reading_desk_loading'),
          color: Colors.white,
        ),
      ),
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.viewModel});

  final BookCardViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final failure = viewModel.failure;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Image.asset(
                AppAssets.mongleSad,
                height: 140,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.menu_book_rounded,
                  size: 64,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(
              '열람 책상을 열지 못했어요',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            Text(
              messageFor(failure?.messageKey ?? 'error.unknown'),
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: Colors.white),
            ),
            if (failure?.retryable ?? false) ...[
              const SizedBox(height: AppSpacing.large),
              AppButton(
                key: const Key('reading_desk_retry'),
                label: '다시 시도',
                onPressed: viewModel.load,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready({
    required this.viewModel,
    required this.onRequestAnother,
    required this.onRest,
    required this.onReturnToShop,
  });

  final BookCardViewModel viewModel;
  final VoidCallback? onRequestAnother;
  final VoidCallback? onRest;
  final VoidCallback? onReturnToShop;

  @override
  Widget build(BuildContext context) {
    final book = viewModel.book!;
    final textTheme = Theme.of(context).textTheme;
    final genre = book.genres.isEmpty ? null : genreLabels[book.genres.first];
    final reason = viewModel.reason;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.small,
        AppSpacing.medium,
        AppSpacing.large,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.large),
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(AppRadii.medium * 2),
              border: Border.all(color: AppColors.naturalWood),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(
                  child: Image.asset(
                    AppAssets.readingOpenBook,
                    height: 96,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: AppSpacing.medium),
                Text(
                  book.title,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.deepWood,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  genre == null ? book.author : '${book.author} · $genre',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const Divider(height: AppSpacing.large * 1.5),
                Text(book.summary, style: textTheme.bodyLarge),
                if (reason != null) ...[
                  const SizedBox(height: AppSpacing.medium),
                  Column(
                    key: const Key('reading_desk_reason'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        viewModel.reasonIsPersonalized ? '사서의 한 줄' : '책 소개 한 줄',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.warmBrown,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(reason, style: textTheme.bodyLarge),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.medium),
                Text(
                  '책 본문은 제공하지 않아요. 책은 직접 구해 읽어 주세요.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.warmBrown,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.medium),
          _Actions(
            viewModel: viewModel,
            onRequestAnother: onRequestAnother,
            onRest: onRest,
            onReturnToShop: onReturnToShop,
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.viewModel,
    required this.onRequestAnother,
    required this.onRest,
    required this.onReturnToShop,
  });

  final BookCardViewModel viewModel;
  final VoidCallback? onRequestAnother;
  final VoidCallback? onRest;
  final VoidCallback? onReturnToShop;

  Future<void> _save(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final failure = (await viewModel.save()).failureOrNull;
    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(messageFor(failure.messageKey))),
      );
    }
  }

  Future<void> _remove(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final failure = (await viewModel.remove()).failureOrNull;
    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(messageFor(failure.messageKey))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = viewModel.book!;
    ButtonStyle onDark() => TextButton.styleFrom(
      minimumSize: const Size(0, 48),
      foregroundColor: Colors.white,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewModel.canSave)
          AppButton(
            key: const Key('reading_desk_save'),
            label: '책장에 보관하기',
            onPressed: () => _save(context),
          )
        else if (viewModel.canRemove)
          OutlinedButton(
            key: const Key('reading_desk_remove'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white),
            ),
            onPressed: () => _remove(context),
            child: const Text('책장에서 빼기'),
          )
        else if (!book.isRecommendable && !viewModel.isSaved)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.small),
            child: Text(
              '지금은 책장에 보관할 수 없는 책이에요',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white),
            ),
          ),
        const SizedBox(height: AppSpacing.small),
        if (onRequestAnother != null)
          TextButton(
            key: const Key('reading_desk_another'),
            style: onDark(),
            onPressed: onRequestAnother,
            child: const Text('다른 책 찾아보기'),
          ),
        if (onRest != null)
          TextButton(
            key: const Key('reading_desk_rest'),
            style: onDark(),
            onPressed: onRest,
            child: const Text('나만의 방에서 쉬기'),
          ),
        if (onReturnToShop != null)
          TextButton(
            key: const Key('reading_desk_return'),
            style: onDark(),
            onPressed: onReturnToShop,
            child: const Text('서점으로 돌아가기'),
          ),
      ],
    );
  }
}
