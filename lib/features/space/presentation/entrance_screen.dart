import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import 'entrance_view_model.dart';

/// 서점 입장 화면. 로그인 없이 랜덤 닉네임으로 바로 입장할 수 있고, 로그인은 선택이다.
///
/// 라우트에 의존하지 않고 [onEnter]·[onLogin] 콜백만 호출한다. 로그인을 마치지
/// 못해도 게스트 입장은 항상 가능하다. [viewModel]은 호출 측이 소유한다.
const _buttonRadius = 28.0;
const _mongleMinHeight = 720.0;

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

  static const _mongle = 'assets/guest_journey/mongle_idle.png';
  static const _onDark = Color(0xFFFFF9EF);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Stack(
      children: [
        // 승인 시안(A02)처럼 갈색으로 눌러 책장·창문은 비치되 글자가 또렷하게 한다.
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x8C5A4030),
                  Color(0x33806040),
                  Color(0x66704020),
                  Color(0xE62A1710),
                ],
                stops: [0, 0.35, 0.65, 1],
              ),
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.large,
                        AppSpacing.large,
                        AppSpacing.large,
                        AppSpacing.medium,
                      ),
                      child: ListenableBuilder(
                        listenable: viewModel,
                        builder: (context, _) => Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: AppSpacing.large),
                            const ExcludeSemantics(child: _LogoBadge()),
                            const SizedBox(height: AppSpacing.medium),
                            Text(
                              '포근문고',
                              style: textTheme.displaySmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                shadows: const [
                                  Shadow(
                                    color: Color(0x66000000),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.small),
                            Text(
                              '마음이 쉬어가는 작은 서점',
                              style: textTheme.titleMedium?.copyWith(
                                color: _onDark,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.small),
                            Text(
                              '오늘의 마음에 어울리는 책을 만나 보세요.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: _onDark.withValues(alpha: 0.9),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.medium),
                            _nicknameCard(textTheme),
                            const SizedBox(height: AppSpacing.small),
                            // 낮은 화면에서는 몽글을 빼 모든 조작을 스크롤 없이 누를 수 있게 한다.
                            if (constraints.maxHeight >= _mongleMinHeight) ...[
                              ExcludeSemantics(
                                child: Image.asset(
                                  _mongle,
                                  height: 168,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.small),
                            ],
                            _enterButton(),
                            const SizedBox(height: AppSpacing.small),
                            _loginButton(),
                            const SizedBox(height: AppSpacing.medium),
                            Text(
                              '로그인 없이도 자유롭게 이용할 수 있어요.',
                              style: textTheme.bodySmall?.copyWith(
                                color: _onDark.withValues(alpha: 0.9),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '포근문고는 전문 상담이나 의료 서비스가 아니에요.',
                              style: textTheme.bodySmall?.copyWith(
                                color: _onDark.withValues(alpha: 0.9),
                              ),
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
        ),
      ],
    );
  }

  Widget _enterButton() => SizedBox(
    width: double.infinity,
    height: 56,
    child: FilledButton(
      key: const Key('entrance_enter'),
      onPressed: viewModel.hasEntered ? null : _enter,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.apricot,
        foregroundColor: AppColors.ink,
        disabledBackgroundColor: AppColors.apricot.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
        ),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      child: const Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.only(left: AppSpacing.small),
              child: ExcludeSemantics(child: Icon(Icons.arrow_forward)),
            ),
          ),
          Text('서점에 들어가기'),
        ],
      ),
    ),
  );

  Widget _loginButton() => SizedBox(
    width: double.infinity,
    height: 56,
    child: OutlinedButton(
      key: const Key('entrance_login'),
      onPressed: onLogin,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
        ),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
      ),
      child: const Text('로그인'),
    ),
  );

  void _enter() {
    final nickname = viewModel.enter();
    if (nickname != null) onEnter(nickname);
  }

  Widget _nicknameCard(TextTheme textTheme) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface.withValues(alpha: 0.92),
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

/// 시안의 원형 책 아이콘.
class _LogoBadge extends StatelessWidget {
  const _LogoBadge();

  @override
  Widget build(BuildContext context) => Container(
    width: 84,
    height: 84,
    decoration: const BoxDecoration(
      color: Color(0xFFFBEBD6),
      shape: BoxShape.circle,
    ),
    child: const Icon(
      Icons.auto_stories_outlined,
      size: 44,
      color: AppColors.walnut,
    ),
  );
}
