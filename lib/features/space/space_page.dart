import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../shared/app_button.dart';

class SpacePage extends StatelessWidget {
  const SpacePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('포근문고')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.medium),
        children: [
          Text('기능 연결 확인', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.medium),
          for (final (label, route) in [
            ('책 찾기', AppRoutes.bookSearch),
            ('감정 서가', AppRoutes.emotionShelf),
            ('사서 대화', AppRoutes.librarian),
            ('도서 추천', AppRoutes.recommendation),
            ('나만의 책장', AppRoutes.bookshelf),
            ('휴식', AppRoutes.rest),
            ('설정', AppRoutes.settings),
            ('선택적 로그인', AppRoutes.auth),
          ]) ...[
            AppButton(
              label: label,
              onPressed: () => Navigator.of(context).pushNamed(route),
            ),
            const SizedBox(height: AppSpacing.small),
          ],
        ],
      ),
    ),
  );
}
