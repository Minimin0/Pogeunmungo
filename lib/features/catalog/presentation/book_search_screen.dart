import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/app_button.dart';
import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/taxonomy.dart';
import '../../../shared/messages/messages_ko.dart';
import 'catalog_view_model.dart';

/// 책 찾기 화면(E01~E08): 검색어 입력, 감정 테마 필터, 결과 목록과 그 상태.
///
/// - 같은 화면의 상태로 로딩(E07, 스켈레톤), 읽기 실패(E08, 다시 시도), 결과
///   없음(E06, 필터 지우기)을 보인다. 별도 라우트가 아니다.
/// - 라우트·전환은 모르고 [onSelectBook]·[onClose] 콜백만 호출한다.
///   [onClose]가 null이면 닫기 버튼을 그리지 않는다.
/// - [viewModel]은 호출 측이 소유하고 해제한다. 첫 읽기(`load`)도 호출 측이 한다.
/// - 표지 이미지는 아직 쓰지 않는다. 모든 도서가 표지 없음(D09)과 같은 자리 표시를
///   쓴다. 에셋 등록과 경로는 팀 합의 뒤에 연결한다.
class BookSearchScreen extends StatefulWidget {
  const BookSearchScreen({
    required this.viewModel,
    required this.onSelectBook,
    this.onClose,
    super.key,
  });

  final CatalogViewModel viewModel;
  final ValueChanged<Book> onSelectBook;
  final VoidCallback? onClose;

  @override
  State<BookSearchScreen> createState() => _BookSearchScreenState();
}

class _BookSearchScreenState extends State<BookSearchScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.viewModel.query);
    widget.viewModel.addListener(_syncField);
  }

  @override
  void didUpdateWidget(BookSearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_syncField);
      widget.viewModel.addListener(_syncField);
      _syncField();
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_syncField);
    _controller.dispose();
    super.dispose();
  }

  /// 필터 지우기처럼 ViewModel이 검색어를 바꾸면 입력창에도 반영한다.
  void _syncField() {
    final query = widget.viewModel.query;
    if (_controller.text != query) {
      _controller.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return SafeArea(
      child: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final failed = viewModel.status == CatalogStatus.error;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(onClose: widget.onClose),
              _SearchField(
                controller: _controller,
                onChanged: viewModel.setQuery,
              ),
              if (!failed) _ThemeChips(viewModel: viewModel),
              Expanded(child: _body(viewModel)),
            ],
          );
        },
      ),
    );
  }

  Widget _body(CatalogViewModel viewModel) {
    switch (viewModel.status) {
      case CatalogStatus.loading:
        return const _Skeleton();
      case CatalogStatus.error:
        return _LoadFailed(viewModel: viewModel);
      case CatalogStatus.ready:
        if (viewModel.isNoResults) return _NoResults(viewModel: viewModel);
        return _BookList(
          books: viewModel.visibleBooks,
          onSelectBook: widget.onSelectBook,
        );
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose});

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.medium,
        AppSpacing.small,
        AppSpacing.small,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    '책 찾기',
                    style: textTheme.headlineSmall?.copyWith(
                      color: AppColors.deepWood,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text('마음에 닿는 책을 직접 골라 봐요', style: textTheme.bodySmall),
              ],
            ),
          ),
          if (onClose != null)
            IconButton(
              key: const Key('catalog_close'),
              tooltip: '닫기',
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded),
            ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
    child: TextField(
      key: const Key('catalog_search_field'),
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: '제목, 저자, 마음 키워드로 찾기',
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.medium),
          borderSide: const BorderSide(color: AppColors.naturalWood),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.medium),
          borderSide: const BorderSide(color: AppColors.naturalWood),
        ),
      ),
    ),
  );
}

/// 가로로 스크롤하는 감정 테마 필터. 화면 가장자리까지 이어진다.
class _ThemeChips extends StatelessWidget {
  const _ThemeChips({required this.viewModel});

  final CatalogViewModel viewModel;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.medium,
      vertical: AppSpacing.small,
    ),
    child: Row(
      children: [
        ChoiceChip(
          key: const Key('catalog_theme_all'),
          label: const Text('전체'),
          selected: viewModel.selectedTheme == null,
          onSelected: (_) => viewModel.selectTheme(null),
        ),
        for (final theme in EmotionTheme.values) ...[
          const SizedBox(width: AppSpacing.small),
          ChoiceChip(
            key: Key('catalog_theme_${theme.slug}'),
            label: Text(theme.label),
            selected: viewModel.selectedTheme == theme,
            onSelected: (_) => viewModel.selectTheme(theme),
          ),
        ],
      ],
    ),
  );
}

class _BookList extends StatelessWidget {
  const _BookList({required this.books, required this.onSelectBook});

  final List<Book> books;
  final ValueChanged<Book> onSelectBook;

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.all(AppSpacing.medium),
    itemCount: books.length,
    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.small),
    itemBuilder: (context, index) =>
        _BookTile(book: books[index], onTap: () => onSelectBook(books[index])),
  );
}

class _BookTile extends StatelessWidget {
  const _BookTile({required this.book, required this.onTap});

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final genre = book.genres.isEmpty ? null : genreLabels[book.genres.first];
    final byline = genre == null ? book.author : '${book.author} · $genre';
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        side: BorderSide(color: AppColors.naturalWood.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.small + 4),
            child: Row(
              children: [
                const _CoverPlaceholder(),
                const SizedBox(width: AppSpacing.medium),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.deepWood,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        byline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                      if (book.themes.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            book.themes.first.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.warmBrown,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const ExcludeSemantics(
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.naturalWood,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 표지가 없을 때(D09)와 같은 자리 표시. 책 표지 에셋은 아직 등록하지 않았다.
class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 44,
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.naturalWood),
      ),
      child: const Icon(Icons.menu_book_rounded, color: AppColors.warmBrown),
    ),
  );
}

/// E07: 불러오는 중. 움직이지 않는 자리 표시라 동작 줄이기 설정과 무관하다.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: '책 목록을 불러오는 중',
    child: ExcludeSemantics(
      child: ListView(
        key: const Key('catalog_skeleton'),
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.medium),
        children: [
          for (var i = 0; i < 4; i++) ...[
            const _SkeletonRow(),
            const SizedBox(height: AppSpacing.small),
          ],
        ],
      ),
    ),
  );
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
    return Container(
      height: 84,
      padding: const EdgeInsets.all(AppSpacing.small + 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadii.medium),
        border: Border.all(color: AppColors.naturalWood.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: AppSpacing.medium),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(180, 14),
                const SizedBox(height: 8),
                bar(110, 10),
                const SizedBox(height: 8),
                bar(70, 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// E08: 읽기 실패. 다시 시도할 수 있는 실패에만 버튼을 보인다. 원인 코드나
/// 예외 문자열은 보이지 않고 [messageFor]의 문구만 쓴다.
class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.viewModel});

  final CatalogViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final failure = viewModel.failure;
    return _CenteredMessage(
      icon: Icons.cloud_off_rounded,
      title: '책 목록을 불러오지 못했어요',
      message: messageFor(failure?.messageKey ?? 'error.unknown'),
      textTheme: textTheme,
      action: (failure?.retryable ?? false)
          ? SizedBox(
              width: double.infinity,
              child: AppButton(
                key: const Key('catalog_retry'),
                label: '다시 시도',
                onPressed: viewModel.load,
              ),
            )
          : null,
    );
  }
}

/// E06: 일치하는 책이 없음. 지울 필터가 있을 때만 필터 지우기를 보인다.
class _NoResults extends StatelessWidget {
  const _NoResults({required this.viewModel});

  final CatalogViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final hasFilters =
        viewModel.selectedTheme != null || viewModel.query.isNotEmpty;
    return _CenteredMessage(
      icon: Icons.search_off_rounded,
      title: '맞는 책을 찾지 못했어요',
      message: '다른 키워드로 찾아보세요',
      textTheme: Theme.of(context).textTheme,
      action: hasFilters
          ? SizedBox(
              width: double.infinity,
              child: AppButton(
                key: const Key('catalog_clear_filters'),
                label: '필터 지우기',
                onPressed: viewModel.clearFilters,
              ),
            )
          : null,
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.textTheme,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final TextTheme textTheme;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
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
                  child: Icon(icon, size: 64, color: AppColors.warmBrown),
                ),
                const SizedBox(height: AppSpacing.medium),
                Text(
                  title,
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.deepWood,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.small),
                Text(
                  message,
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.large),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
