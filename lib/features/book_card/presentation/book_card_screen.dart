import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/app_button.dart';
import '../../../shared/assets/app_assets.dart';
import '../../../shared/audio/sfx_id.dart';
import '../../../shared/audio/sfx_scope.dart';
import '../../../shared/catalog/book.dart';
import '../../../shared/catalog/taxonomy.dart';
import '../../../shared/messages/messages_ko.dart';
import 'book_card_view_model.dart';

/// 책 카드 화면(D01~D04, D09): 앞면·뒷면, 표지 없음, 책장 보관.
///
/// - 추천 이유는 받은 문구만 보인다. 맞춤 이유(`reasonIsPersonalized`)일 때만
///   "사서의 한 줄"로 표시하고, 기본 이유는 맞춤처럼 보이지 않게 "책 소개 한 줄"로
///   표시한다. 이유가 없으면 이유 영역 자체를 그리지 않는다.
/// - 표지 이미지가 없는 도서(D09)는 등록된 대체 표지와 안내 문구를 쓴다.
/// - 라우트는 모르고 [onClose]·[onRequestAnother] 콜백만 호출하며, 둘 다 null이면
///   해당 버튼을 그리지 않는다. [viewModel]은 호출 측이 소유하고 첫 `load()`도
///   호출 측이 한다.
class BookCardScreen extends StatelessWidget {
  const BookCardScreen({
    required this.viewModel,
    this.onClose,
    this.onRequestAnother,
    this.onOpenReadingDesk,
    super.key,
  });

  final BookCardViewModel viewModel;
  final VoidCallback? onClose;
  final VoidCallback? onRequestAnother;

  /// 열람 책상(D05)으로 간다. null이면 열람 버튼을 그리지 않는다.
  final VoidCallback? onOpenReadingDesk;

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
              _TopBar(onClose: onClose),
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
          onOpenReadingDesk: onOpenReadingDesk,
        );
    }
  }
}

/// 열람 공간 배경을 흐리게 깔고 어둡게 눌러 카드가 돋보이게 한다.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Image.asset(
            AppAssets.readingCornerBackground,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.cream),
          ),
        ),
        ColoredBox(color: AppColors.deepWood.withValues(alpha: 0.6)),
      ],
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onClose});

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.medium,
      AppSpacing.small,
      AppSpacing.medium,
      AppSpacing.medium,
    ),
    child: Row(
      children: [
        if (onClose != null) ...[
          // 시안(D01)의 둥근 뒤로 가기 칩.
          Material(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(18),
            child: IconButton(
              key: const Key('book_card_close'),
              tooltip: '닫기',
              color: AppColors.ink,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              onPressed: onClose,
              icon: const Icon(Icons.chevron_left_rounded, size: 30),
            ),
          ),
          const SizedBox(width: AppSpacing.small),
        ],
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.medium,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppColors.ink.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    '책 카드',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '추천 도서',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: Colors.white70),
                ),
              ],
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
      label: '책 카드를 불러오는 중',
      child: const ExcludeSemantics(
        child: CircularProgressIndicator(
          key: Key('book_card_loading'),
          color: Colors.white,
        ),
      ),
    ),
  );
}

/// 읽기 실패. 다시 시도할 수 있는 실패에만 버튼을 보이고 원인 코드는 노출하지 않는다.
class _Failed extends StatelessWidget {
  const _Failed({required this.viewModel});

  final BookCardViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final failure = viewModel.failure;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.large),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.large),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(AppRadii.medium),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Image.asset(
                AppAssets.mongleSad,
                height: 160,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.sentiment_dissatisfied_rounded,
                  size: 64,
                  color: AppColors.warmBrown,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(
              '책 카드를 불러오지 못했어요',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.deepWood,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.small),
            Text(
              messageFor(failure?.messageKey ?? 'error.unknown'),
              textAlign: TextAlign.center,
            ),
            if (failure?.retryable ?? false) ...[
              const SizedBox(height: AppSpacing.large),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  key: const Key('book_card_retry'),
                  label: '다시 시도',
                  onPressed: viewModel.load,
                ),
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
    required this.onOpenReadingDesk,
  });

  final BookCardViewModel viewModel;
  final VoidCallback? onRequestAnother;
  final VoidCallback? onOpenReadingDesk;

  @override
  Widget build(BuildContext context) {
    final book = viewModel.book!;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        0,
        AppSpacing.medium,
        AppSpacing.large,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: viewModel.isBackSide
                ? _CardBack(
                    key: const ValueKey('back'),
                    book: book,
                    reason: viewModel.reason,
                    personalized: viewModel.reasonIsPersonalized,
                    onOpenReadingDesk: onOpenReadingDesk,
                  )
                : _CardFront(
                    key: const ValueKey('front'),
                    book: book,
                    reason: viewModel.reason,
                    personalized: viewModel.reasonIsPersonalized,
                  ),
          ),
          const SizedBox(height: AppSpacing.medium),
          if (viewModel.savedNotice) _SavedNotice(viewModel: viewModel),
          _Actions(
            viewModel: viewModel,
            onRequestAnother: onRequestAnother,
            onOpenReadingDesk: onOpenReadingDesk,
          ),
        ],
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.medium),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(36),
    ),
    child: child,
  );
}

class _CardFront extends StatelessWidget {
  const _CardFront({
    required this.book,
    required this.reason,
    required this.personalized,
    super.key,
  });

  final Book book;
  final String? reason;
  final bool personalized;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final genre = book.genres.isEmpty ? null : genreLabels[book.genres.first];
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardHeader(sideLabel: '앞면 1/2'),
          const SizedBox(height: AppSpacing.small),
          _Cover(book: book),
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
          const SizedBox(height: AppSpacing.small),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.small,
            runSpacing: 4,
            children: [for (final theme in book.themes) _Tag(theme.label)],
          ),
          if (reason != null) ...[
            const Divider(height: AppSpacing.large * 1.5),
            Column(
              key: const Key('book_card_reason'),
              children: [
                Text(
                  personalized ? '사서의 한 줄' : '책 소개 한 줄',
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.warmBrown,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reason!,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.deepWood,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 표지가 없을 때(D09) 대체 표지와 안내 문구를 보인다.
class _Cover extends StatelessWidget {
  const _Cover({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.small),
          decoration: BoxDecoration(
            color: const Color(0xFFEBE3D8),
            borderRadius: BorderRadius.circular(32),
          ),
          child: Image.asset(
            AppAssets.substituteCoverFor(book.id),
            height: 112,
            errorBuilder: (_, _, _) => const Icon(
              Icons.menu_book_rounded,
              size: 96,
              color: AppColors.warmBrown,
            ),
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text('표지 이미지는 준비 중이에요', style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.naturalWood.withValues(alpha: 0.6)),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: AppColors.warmBrown),
    ),
  );
}

class _CardBack extends StatelessWidget {
  const _CardBack({
    required this.book,
    required this.reason,
    required this.personalized,
    required this.onOpenReadingDesk,
    super.key,
  });

  final Book book;
  final String? reason;
  final bool personalized;
  final VoidCallback? onOpenReadingDesk;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final facts = <String>[
      if (book.publisher != null) '출판사 ${book.publisher}',
      if (book.publishedOn != null) '출간 ${book.publishedOn}',
    ];
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardHeader(sideLabel: '뒷면 2/2'),
          const SizedBox(height: AppSpacing.small),
          Text(
            book.title,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.deepWood,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          Text(book.summary, style: textTheme.bodyLarge),
          if (book.keywords.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.medium),
            Wrap(
              spacing: AppSpacing.small,
              runSpacing: 4,
              children: [for (final word in book.keywords) _Tag(word)],
            ),
          ],
          if (facts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.medium),
            Text(facts.join(' · '), style: textTheme.bodySmall),
          ],
          if (reason != null) ...[
            const SizedBox(height: AppSpacing.small),
            TextButton(
              key: const Key('book_card_reason_detail'),
              style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: () => _showReasonSheet(
                context,
                reason: reason!,
                personalized: personalized,
                onOpenReadingDesk: onOpenReadingDesk,
              ),
              child: const Text('추천 이유 보기'),
            ),
          ],
        ],
      ),
    );
  }
}

class _SavedNotice extends StatelessWidget {
  const _SavedNotice({required this.viewModel});

  final BookCardViewModel viewModel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.small),
    child: Container(
      key: const Key('book_card_saved_notice'),
      padding: const EdgeInsets.only(left: AppSpacing.medium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadii.medium),
      ),
      child: Row(
        children: [
          const Expanded(child: Text('책장에 보관했어요')),
          IconButton(
            key: const Key('book_card_notice_close'),
            tooltip: '알림 닫기',
            onPressed: viewModel.dismissSavedNotice,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    ),
  );
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.viewModel,
    required this.onRequestAnother,
    required this.onOpenReadingDesk,
  });

  final BookCardViewModel viewModel;
  final VoidCallback? onRequestAnother;
  final VoidCallback? onOpenReadingDesk;

  @override
  Widget build(BuildContext context) {
    final book = viewModel.book!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onOpenReadingDesk != null) ...[
          _ActionButton(
            key: const Key('book_card_read'),
            label: '책 열람하기',
            icon: Icons.auto_stories_outlined,
            primary: true,
            onPressed: onOpenReadingDesk,
          ),
          const SizedBox(height: AppSpacing.small),
        ],
        if (viewModel.canSave)
          _ActionButton(
            key: const Key('book_card_save'),
            label: '책장에 보관하기',
            icon: Icons.bookmark_border_rounded,
            onPressed: () async {
              final sfx = SfxScope.of(context);
              final result = await viewModel.save();
              if (result.isSuccess) sfx.play(SfxId.shelveBook);
            },
          )
        else if (viewModel.canRemove)
          OutlinedButton(
            key: const Key('book_card_remove'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white),
            ),
            onPressed: viewModel.remove,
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
        TextButton(
          key: const Key('book_card_flip'),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 48),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            SfxScope.of(context).play(SfxId.pageTurn);
            viewModel.flip();
          },
          child: Text(viewModel.isBackSide ? '앞면 보기' : '뒷면 보기'),
        ),
        if (onRequestAnother != null)
          TextButton(
            key: const Key('book_card_another'),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: Colors.white,
            ),
            onPressed: onRequestAnother,
            child: const Text('다른 책 추천받기'),
          ),
      ],
    );
  }
}

/// 카드 맨 위의 "오늘의 책" 칩과 면 표시(앞면 1/2).
class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.sideLabel});

  final String sideLabel;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpacing.small,
    runSpacing: 4,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFDEE5D3),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          '오늘의 책',
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600),
        ),
      ),
      Text(
        sideLabel,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: AppColors.walnut),
      ),
    ],
  );
}

/// 시안(D01)의 아래쪽 큰 행동 버튼. 주요 행동은 살구색, 보조 행동은 밝은 면에 테두리.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
      side: primary ? BorderSide.none : const BorderSide(color: AppColors.line),
    );
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(56)),
      shape: WidgetStatePropertyAll(shape),
      backgroundColor: WidgetStatePropertyAll(
        primary ? AppColors.apricot : AppColors.surface,
      ),
      foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    );
    return FilledButton(
      onPressed: onPressed,
      style: style,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.small),
              child: ExcludeSemantics(child: Icon(icon)),
            ),
          ),
          Text(label),
        ],
      ),
    );
  }
}

/// D04: 추천 이유를 크게 보여 주는 시트. 받은 문구만 보이며 새 문구를 만들지 않는다.
/// 맞춤 이유일 때만 "사서의 한 줄", 아니면 "책 소개 한 줄"로 구분한다.
Future<void> _showReasonSheet(
  BuildContext context, {
  required String reason,
  required bool personalized,
  required VoidCallback? onOpenReadingDesk,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: AppColors.cream,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (sheetContext) {
    final textTheme = Theme.of(sheetContext).textTheme;
    return ConstrainedBox(
      key: const Key('book_card_reason_sheet'),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(sheetContext).size.height * 0.7,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        personalized ? '사서의 한 줄' : '책 소개 한 줄',
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.deepWood,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('book_card_reason_close'),
                    tooltip: '닫기',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.small),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(reason, style: textTheme.bodyLarge),
                ),
              ),
              if (onOpenReadingDesk != null) ...[
                const SizedBox(height: AppSpacing.medium),
                AppButton(
                  key: const Key('book_card_reason_read'),
                  label: '책 열람하기',
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    onOpenReadingDesk();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  },
);
