import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
import '../shared/audio/sfx_scope.dart';

class PogeunmungoApp extends StatefulWidget {
  /// [services]를 주면 그 저장소를 쓰고(테스트), 없으면 앱이 로컬 저장소를
  /// 만들어 소유한다.
  const PogeunmungoApp({
    this.services,
    this.authRepository,
    this.localClient,
    this.authNotice,
    super.key,
  });

  final AppServices? services;
  final AuthRepository? authRepository;
  final SupabaseClient? localClient;
  final String? authNotice;

  @override
  State<PogeunmungoApp> createState() => _PogeunmungoAppState();
}

class _PogeunmungoAppState extends State<PogeunmungoApp> {
  late final AppServices _services =
      widget.services ??
      AppServices.local(
        auth: widget.authRepository,
        localClient: widget.localClient,
      );

  @override
  void initState() {
    super.initState();
    // 앱이 백그라운드로 가면 BGM을 멈추고 돌아오면 이어 튼다.
    _services.sceneAudio.attach();
  }

  @override
  void dispose() {
    _services.sceneAudio.detach();
    if (widget.services == null) _services.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SfxScope(
    player: _services.sfx,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '포근문고',
      theme: AppTheme.light,
      home: GuestJourneyPage(
        catalog: _services.catalog,
        audio: _services.audio,
        sceneAudio: _services.sceneAudio,
        history: _services.history,
        privateData: _services.privateData,
      ),
      routes: {
        AppRoutes.auth: (routeContext) => _services.auth == null
            ? widget.authNotice == null
                  ? const FeaturePlaceholder(title: '로그인')
                  : Scaffold(
                      appBar: AppBar(title: const Text('로그인')),
                      body: Center(child: Text(widget.authNotice!)),
                    )
            : AuthPage(
                repository: _services.auth!,
                startupNotice: widget.authNotice,
                onAuthenticated: () => Navigator.of(routeContext).pop(),
              ),
        AppRoutes.librarian: (_) => const FeaturePlaceholder(title: '사서 대화'),
        AppRoutes.recommendation: (_) =>
            const FeaturePlaceholder(title: '도서 추천'),
        AppRoutes.bookshelf: (_) => bookshelfPage(_services),
        AppRoutes.rest: (_) => restPage(_services),
        AppRoutes.togetherRoom: (_) => togetherPage(_services),
        AppRoutes.entrance: (_) => const FeaturePlaceholder(title: '서점 입장'),
        AppRoutes.bookSearch: (_) => bookSearchPage(_services),
        AppRoutes.emotionShelf: (_) => bookSearchPage(_services),
        AppRoutes.settings: (_) => SettingsPage(
          conversations: _services.conversations,
          history: _services.history,
          audio: _services.audio,
          auth: _services.auth,
          privateData: _services.privateData,
        ),
      },
      onGenerateRoute: (settings) => generateAppRoute(settings, _services),
      onUnknownRoute: (_) => MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('화면 오류')),
          body: const SafeArea(
            child: AppStatus.error(message: '화면을 찾을 수 없습니다'),
          ),
        ),
      ),
    ),
  );
}
