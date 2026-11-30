import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/app_button.dart';
import 'entrance_view_model.dart';

/// 서점 입장 화면. 로그인 없이 랜덤 닉네임으로 바로 입장할 수 있고, 로그인은 선택이다.
///
/// 라우트에 의존하지 않고 [onEnter]·[onLogin] 콜백만 호출한다. 로그인을 마치지
/// 못해도 게스트 입장은 항상 가능하다. [viewModel]은 호출 측이 소유한다.
class EntranceScreen extends StatelessWidget {
  const EntranceScreen({
    required this.viewModel,
    required this.onEnter,
    required this.onLogin,
    super.key,
  });

  final EntranceViewModel viewModel;

  /// 입장할 때 한 번 호출한다. 인자는 화면에 보이던 게스트 닉네임이다.
  final ValueChanged<String> onEnter;

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.large),
                  child: ListenableBuilder(
                    listenable: viewModel,
                    builder: (context, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const ExcludeSemantics(
                          child: Icon(
                            Icons.menu_book_rounded,
                            size: 64,
                            color: AppColors.warmBrown,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.medium),
                        Text(
                          '포근문고',
                          style: textTheme.headlineMedium?.copyWith(
                            color: AppColors.deepWood,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.small),
                        Text(
                          '마음이 지친 날, 책 한 권이 먼저 다가오는 곳.',
                          style: textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.large * 1.5),
                        _nicknameCard(textTheme),
                        const SizedBox(height: AppSpacing.large),
                        SizedBox(
                          width: double.infinity,
                          child: AppButton(
                            key: const Key('entrance_enter'),
                            label: '서점에 들어가기',
                            onPressed: viewModel.hasEntered ? null : _enter,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.small),
                        TextButton(
                          key: const Key('entrance_login'),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          onPressed: onLogin,
                          child: const Text('로그인하기'),
                        ),
                        const SizedBox(height: AppSpacing.large),
                        Text(
                          '로그인하지 않아도 모두 이용할 수 있어요.',
                          style: textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.small),
                        Text(
                          '포근문고는 전문 상담이나 의료 서비스가 아니에요.',
                          style: textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _enter() {
    final nickname = viewModel.enter();
    if (nickname != null) onEnter(nickname);
  }

  Widget _nicknameCard(TextTheme textTheme) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.cream,
      borderRadius: BorderRadius.circular(AppRadii.medium),
      border: Border.all(color: AppColors.naturalWood),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: AppSpacing.small,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('오늘의 방문객', style: textTheme.bodySmall),
                Text(
                  viewModel.nickname,
                  key: const Key('entrance_nickname'),
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.deepWood,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('entrance_reroll'),
            tooltip: '닉네임 다시 정하기',
            onPressed: viewModel.hasEntered ? null : viewModel.reroll,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    ),
  );
}
