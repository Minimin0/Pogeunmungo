import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/app_button.dart';
import '../../../shared/assets/app_assets.dart';
import '../../../shared/catalog/taxonomy.dart';
import '../../../shared/messages/messages_ko.dart';
import '../../../shared/result/domain_failure.dart';
import 'bookshelf_view_model.dart';

/// 나만의 책장 화면(J01~J04): 보관한 책 목록, 빈 책장, 빼기 확인.
///
/// - 보관한 책은 최근에 보관한 순서로 보인다. 더 이상 추천하지 않는(비활성) 책도
///   남아 있고 열람할 수 있다. 카탈로그에서 찾을 수 없는 책은 열 수 없고 빼기만
///   가능하다.
/// - 빼기는 확인을 거친다. 실패하면 안내를 보이고 책은 그대로 둔다.
/// - 라우트는 모르고 [onOpenBook]·[onFindBooks]·[onClose] 콜백만 호출한다.
///   [onFindBooks]·[onClose]가 null이면 해당 버튼을 그리지 않는다.
/// - [viewModel]은 호출 측이 소유하고 첫 `load()`도 호출 측이 한다.
class BookshelfScreen extends StatelessWidget {
  const BookshelfScreen({
    required this.viewModel,
    required this.onOpenBook,
    this.onFindBooks,
    this.onClose,
    super.key,
  });

  final BookshelfViewModel viewModel;

  /// 책을 누르면 그 책의 ID를 받는다.
  final ValueChanged<String> onOpenBook;

  final VoidCallback? onFindBooks;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(onClose: onClose),
          Expanded(child: _body(context)),
        ],
      ),
    ),
  );

  Widget _body(BuildContext context) {
    switch (viewModel.status) {
      case BookshelfStatus.loading:
        return const _Loading();
      case BookshelfStatus.error:
        return _LoadFailed(viewModel: viewModel);
      case BookshelfStatus.ready:
        if (viewModel.isEmpty) return _Empty(onFindBooks: onFindBooks);
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.medium),
          itemCount: viewModel.entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.small),
          itemBuilder: (context, index) => _EntryTile(
            entry: viewModel.entries[index],
            onOpen: onOpenBook,
            onRemove: () => _confirmRemove(context, viewModel.entries[index]),
          ),
        );
    }
  }

  Future<void> _confirmRemove(
    BuildContext context,
    BookshelfEntry entry,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('책장에서 뺄까요?'),
        content: const Text('다시 보관할 수 있어요.'),
        actions: [
          TextButton(
            key: const Key('bookshelf_cancel_remove'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            key: const Key('bookshelf_confirm_remove'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('빼기'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await viewModel.remove(entry.item.bookId);
    final failure = result.failureOrNull;
    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(messageFor(failure.messageKey))),
      );
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose});

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.medium,
      AppSpacing.medium,
      AppSpacing.small,
      AppSpacing.small,
    ),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              '나만의 책장',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.deepWood,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (onClose != null)
          IconButton(
            key: const Key('bookshelf_close'),
            tooltip: '닫기',
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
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
      label: '책장을 불러오는 중',
      child: const ExcludeSemantics(
        child: CircularProgressIndicator(key: Key('bookshelf_loading')),
      ),
    ),
  );
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.onOpen,
    required this.onRemove,
  });

  final BookshelfEntry entry;
  final ValueChanged<String> onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final book = entry.book;
    final genre = book == null || book.genres.isEmpty
        ? null
        : genreLabels[book.genres.first];
    final bookId = entry.item.bookId;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        side: BorderSide(color: AppColors.naturalWood.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.medium),
              onTap: book == null ? null : () => onOpen(bookId),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 72),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.small + 4),
                  child: Row(
                    children: [
                      _Cover(bookId: bookId),
                      const SizedBox(width: AppSpacing.medium),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              book?.title ?? '책 정보를 찾을 수 없어요',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.deepWood,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (book != null)
                              Text(
                                genre == null
                                    ? book.author
                                    : '${book.author} · $genre',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall,
                              ),
                            if (entry.isRetired)
                              Text(
                                '더 이상 새로 추천하지 않는 책이에요',
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.warmBrown,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            key: Key('bookshelf_remove_$bookId'),
            tooltip: '책장에서 빼기',
            onPressed: onRemove,
            icon: const Icon(Icons.bookmark_remove_outlined),
          ),
        ],
      ),
    );
  }
}

/// 표지 이미지가 없는 도서와 같은 대체 표지를 쓴다. 책 표지 에셋은 아직 쓰지 않는다.
class _Cover extends StatelessWidget {
  const _Cover({required this.bookId});

  final String bookId;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 44,
      height: 60,
      child: Image.asset(
        AppAssets.substituteCoverFor(bookId),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.menu_book_rounded, color: AppColors.warmBrown),
      ),
    ),
  );
}

/// J02: 보관한 책이 없을 때.
class _Empty extends StatelessWidget {
  const _Empty({required this.onFindBooks});

  final VoidCallback? onFindBooks;

  @override
  Widget build(BuildContext context) => _CenteredMessage(
    key: const Key('bookshelf_empty'),
    title: '아직 보관한 책이 없어요',
    message: '마음에 드는 책을 만나면 책장에 보관해 보세요.',
    image: AppAssets.mongleNeutral,
    action: onFindBooks == null
        ? null
        : AppButton(
            key: const Key('bookshelf_find'),
            label: '책 찾으러 가기',
            onPressed: onFindBooks,
          ),
  );
}

/// 읽기 실패. 다시 시도할 수 있는 실패에만 버튼을 보이고 원인 코드는 노출하지 않는다.
class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.viewModel});

  final BookshelfViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final failure = viewModel.failure;
    return _CenteredMessage(
      title: '책장을 불러오지 못했어요',
      message: messageFor(failure?.messageKey ?? 'error.unknown'),
      image: AppAssets.mongleSad,
      action: _retryable(failure)
          ? AppButton(
              key: const Key('bookshelf_retry'),
              label: '다시 시도',
              onPressed: viewModel.load,
            )
          : null,
    );
  }

  bool _retryable(DomainFailure? failure) => failure?.retryable ?? false;
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.title,
    required this.message,
    required this.image,
    this.action,
    super.key,
  });

  final String title;
  final String message;
  final String image;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.large),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Image.asset(
                      image,
                      height: 160,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.menu_book_rounded,
                        size: 64,
                        color: AppColors.warmBrown,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.deepWood,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  if (action != null) ...[
                    const SizedBox(height: AppSpacing.large),
                    SizedBox(width: double.infinity, child: action),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
