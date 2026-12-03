import 'package:flutter/material.dart';

import '../features/space/space_page.dart';
import '../shared/app_status.dart';
import '../shared/feature_placeholder.dart';
import 'app_router.dart';
import 'app_services.dart';
import 'screen_hosts.dart';
import 'routes.dart';
import 'theme.dart';

class PogeunmungoApp extends StatefulWidget {
  /// [services]를 주면 그 저장소를 쓰고(테스트), 없으면 앱이 로컬 저장소를
  /// 만들어 소유한다.
  const PogeunmungoApp({this.services, super.key});

  final AppServices? services;

  @override
  State<PogeunmungoApp> createState() => _PogeunmungoAppState();
}

class _PogeunmungoAppState extends State<PogeunmungoApp> {
  late final AppServices _services = widget.services ?? AppServices.local();

  @override
  void dispose() {
    if (widget.services == null) _services.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '포근문고',
    theme: AppTheme.light,
    routes: {
      AppRoutes.space: (_) => const SpacePage(),
      AppRoutes.auth: (_) => const FeaturePlaceholder(title: '로그인'),
      AppRoutes.librarian: (_) => const FeaturePlaceholder(title: '사서 대화'),
      AppRoutes.recommendation: (_) => const FeaturePlaceholder(title: '도서 추천'),
      AppRoutes.bookshelf: (_) => bookshelfPage(_services),
      AppRoutes.rest: (_) => const FeaturePlaceholder(title: '휴식'),
      AppRoutes.entrance: (_) => const FeaturePlaceholder(title: '서점 입장'),
      AppRoutes.bookSearch: (_) => bookSearchPage(_services),
      AppRoutes.emotionShelf: (_) => bookSearchPage(_services),
      AppRoutes.settings: (_) => const FeaturePlaceholder(title: '설정'),
      AppRoutes.readingDesk: (_) => const FeaturePlaceholder(title: '열람 책상'),
    },
    onGenerateRoute: (settings) => generateAppRoute(settings, _services),
    onUnknownRoute: (_) => MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('화면 오류')),
        body: const SafeArea(child: AppStatus.error(message: '화면을 찾을 수 없습니다')),
      ),
    ),
  );
}
