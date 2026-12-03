import 'package:flutter/material.dart';

import '../shared/app_status.dart';
import '../shared/feature_placeholder.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/presentation/auth_page.dart';
import 'app_router.dart';
import 'app_services.dart';
import 'screen_hosts.dart';
import 'guest_journey_page.dart';
import 'routes.dart';
import 'theme.dart';

class PogeunmungoApp extends StatefulWidget {
  /// [services]를 주면 그 저장소를 쓰고(테스트), 없으면 앱이 로컬 저장소를
  /// 만들어 소유한다.
  const PogeunmungoApp({this.services, this.authRepository, super.key});

  final AppServices? services;
  final AuthRepository? authRepository;

  @override
  State<PogeunmungoApp> createState() => _PogeunmungoAppState();
}

class _PogeunmungoAppState extends State<PogeunmungoApp> {
  late final AppServices _services =
      widget.services ?? AppServices.local(auth: widget.authRepository);

  @override
  void dispose() {
    if (widget.services == null) _services.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '포근문고',
    theme: AppTheme.light,
    home: GuestJourneyPage(audio: _services.audio, history: _services.history),
    routes: {
      AppRoutes.auth: (routeContext) => _services.auth == null
          ? const FeaturePlaceholder(title: '로그인')
          : AuthPage(
              repository: _services.auth!,
              onAuthenticated: () => Navigator.of(routeContext).pop(),
            ),
      AppRoutes.librarian: (_) => const FeaturePlaceholder(title: '사서 대화'),
      AppRoutes.recommendation: (_) => const FeaturePlaceholder(title: '도서 추천'),
      AppRoutes.bookshelf: (_) => bookshelfPage(_services),
      AppRoutes.rest: (_) => const FeaturePlaceholder(title: '휴식'),
      AppRoutes.entrance: (_) => const FeaturePlaceholder(title: '서점 입장'),
      AppRoutes.bookSearch: (_) => bookSearchPage(_services),
      AppRoutes.emotionShelf: (_) => bookSearchPage(_services),
      AppRoutes.settings: (_) => SettingsPage(
        conversations: _services.conversations,
        history: _services.history,
        audio: _services.audio,
        auth: _services.auth,
      ),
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
