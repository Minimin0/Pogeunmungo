import 'package:flutter/material.dart';

import '../features/space/space_page.dart';
import '../shared/app_status.dart';
import '../shared/feature_placeholder.dart';
import 'routes.dart';
import 'theme.dart';

class PogeunmungoApp extends StatelessWidget {
  const PogeunmungoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '포근문고',
    theme: AppTheme.light,
    routes: {
      AppRoutes.space: (_) => const SpacePage(),
      AppRoutes.auth: (_) => const FeaturePlaceholder(title: '로그인'),
      AppRoutes.librarian: (_) => const FeaturePlaceholder(title: '사서 대화'),
      AppRoutes.recommendation: (_) => const FeaturePlaceholder(title: '도서 추천'),
      AppRoutes.bookshelf: (_) => const FeaturePlaceholder(title: '나만의 책장'),
      AppRoutes.rest: (_) => const FeaturePlaceholder(title: '휴식'),
    },
    onUnknownRoute: (_) => MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('화면 오류')),
        body: const SafeArea(child: AppStatus.error(message: '화면을 찾을 수 없습니다')),
      ),
    ),
  );
}
