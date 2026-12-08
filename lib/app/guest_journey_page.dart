import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../features/audio/data/silent_audio_port.dart';
import '../features/audio/domain/audio_controller.dart';
import '../features/audio/domain/scene_audio.dart';
import '../features/librarian/presentation/librarian_page.dart';
import '../features/catalog/domain/catalog_repository.dart';
import '../features/recommendation/data/memory_recommendation_history.dart';
import '../features/recommendation/presentation/another_book_request.dart';
import '../features/recommendation/presentation/recommendation_catalog_gate.dart';
import '../features/recommendation/presentation/recommendation_page.dart';
import '../features/settings/data/supabase_private_data_repository.dart';
import '../features/rest/presentation/my_room_page.dart';
import '../features/together/presentation/together_page.dart';
import '../features/space/domain/space_layout.dart';
import '../features/space/domain/space_movement.dart';
import '../features/space/domain/world_point.dart';
import '../features/space/presentation/entrance_screen.dart';
import '../features/space/presentation/entrance_view_model.dart';
import '../features/space/domain/shop_atmosphere.dart';
import '../features/space/presentation/shop_atmosphere_overlay.dart';
import '../features/space/presentation/space_view.dart';
import '../features/space/presentation/space_view_model.dart';
import '../shared/assets/app_assets.dart';
import '../shared/catalog/taxonomy.dart';
import '../shared/space/interaction_id.dart';
import '../shared/audio/sfx_id.dart';
import '../shared/audio/sfx_scope.dart';
import 'theme.dart';
import 'routes.dart';

const _shop = 'assets/guest_journey/shop_empty.png';
const _counter = 'assets/guest_journey/counter_labeled.png';
const _mongle = 'assets/guest_journey/mongle_idle.png';

/// 서점 공간 카메라 확대 배율. 캐릭터를 따라가며 월드를 이만큼 확대해 보여 준다.
/// 시뮬레이터에서 보고 정한 **임시 값**이다.
const _cameraZoom = 1.5;

class GuestJourneyPage extends StatefulWidget {
  const GuestJourneyPage({
    required this.catalog,
    this.audio,
    this.history,
    this.privateData,
    this.sceneAudio,
    this.clock = DateTime.now,
    super.key,
  });

  /// 추천·검색·책 카드·책장이 함께 쓰는 공용 카탈로그.
  final CatalogRepository catalog;
  final AudioController? audio;

  /// 장면별 BGM. 없으면 음악 없이 동작한다(위젯 테스트 등).
  final SceneAudio? sceneAudio;
  final RecommendationHistory? history;
  final PrivateDataRepository? privateData;

  /// 시간대별 서점 분위기에 쓰는 시계. 테스트에서 바꿀 수 있다.
  final DateTime Function() clock;

  @override
  State<GuestJourneyPage> createState() => _GuestJourneyPageState();
}

class _GuestJourneyPageState extends State<GuestJourneyPage>
    with WidgetsBindingObserver {
  static const _shopIdleFrames = [
    'assets/images/characters/animation/frames/mongle/idle/00.png',
    'assets/images/characters/animation/frames/mongle/idle/01.png',
    'assets/images/characters/animation/frames/mongle/idle/02.png',
    'assets/images/characters/animation/frames/mongle/idle/03.png',
  ];
  static const _shopBlink =
      'assets/images/characters/animation/frames/mongle/expression_blink/00.png';
  late EntranceViewModel _entrance = EntranceViewModel();
  late SpaceViewModel _space = _newSpace();
  bool _inside = false;
  bool _openingLibrarian = false;
  bool _openingRecommendation = false;
  Timer? _shopMongleTimer;
  Timer? _shopBlinkTimer;
  Timer? _shopBlinkOpenTimer;
  int _shopMongleFrame = 0;
  late final ValueNotifier<String> _shopMongleAsset = ValueNotifier(
    _shopIdleFrames.first,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inside) _startShopMongle();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _stopShopMongle();
    } else if (state == AppLifecycleState.resumed && _inside) {
      _startShopMongle();
    }
  }

  void _startShopMongle() {
    _stopShopMongle();
    _shopMongleFrame = 0;
    _shopMongleAsset.value = _shopIdleFrames.first;
    if (!_inside ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      return;
    }
    for (final frame in [..._shopIdleFrames, _shopBlink]) {
      unawaited(precacheImage(AssetImage(frame), context));
    }
    _shopMongleTimer = Timer.periodic(const Duration(milliseconds: 360), (_) {
      if (!mounted || !_inside || _shopBlinkOpenTimer?.isActive == true) return;
      _shopMongleFrame = (_shopMongleFrame + 1) % _shopIdleFrames.length;
      _shopMongleAsset.value = _shopIdleFrames[_shopMongleFrame];
    });
    _shopBlinkTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_inside) return;
      _shopMongleAsset.value = _shopBlink;
      _shopBlinkOpenTimer = Timer(const Duration(milliseconds: 180), () {
        if (mounted && _inside) {
          _shopMongleAsset.value = _shopIdleFrames[_shopMongleFrame];
        }
      });
    });
  }

  void _stopShopMongle() {
    _shopMongleTimer?.cancel();
    _shopMongleTimer = null;
    _shopBlinkTimer?.cancel();
    _shopBlinkTimer = null;
    _shopBlinkOpenTimer?.cancel();
    _shopBlinkOpenTimer = null;
  }

  SpaceViewModel _newSpace() => SpaceViewModel(
    movement: SpaceMovement(
      layout: SpaceLayout(
        worldSize: const Size(390, 737),
        obstacles: const [Rect.fromLTWH(72.5, 361.31, 245, 91.69)],
        // 배경의 바닥만 걷는다. 발 중심 기준이며 캐릭터 그림은 발에서 위로 크고
        // 좌우로 약 ±45 퍼지므로 여유를 둔다: 위쪽은 뒷벽 아래선(y≈432)에서
        // 조금 떨어지고, 좌우는 옆 책장(x≈22, x≈367)에 그림이 겹치지 않게 한다.
        // 배경 이미지를 보고 정한 값이다.
        walkArea: const Rect.fromLTRB(70, 470, 320, 737),
        zones: const [
          InteractionZone(
            interactionId: 'librarianCounter',
            center: WorldPoint(195, 490),
            interactionRadius: 85,
          ),
          InteractionZone(
            interactionId: 'togetherRoom',
            center: WorldPoint(62, 650),
            interactionRadius: 35,
          ),
          InteractionZone(
            interactionId: 'myRoom',
            center: WorldPoint(330, 650),
            interactionRadius: 35,
          ),
        ],
      ),
      start: const WorldPoint(195, 632),
      radius: 28,
      speed: 120,
    ),
  );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopShopMongle();
    _shopMongleAsset.dispose();
    _entrance.dispose();
    _space.dispose();
    super.dispose();
  }

  void _enter(String _) {
    SfxScope.of(context).play(SfxId.doorBell);
    setState(() => _inside = true);
    _startShopMongle();
    _scene(AudioScene.shop);
  }

  void _leave() {
    _stopShopMongle();
    SfxScope.of(context).play(SfxId.doorClose);
    _leaveScene();
    _space.dispose();
    _entrance.dispose();
    setState(() {
      _space = _newSpace();
      _entrance = EntranceViewModel();
      _inside = false;
    });
  }

  void _interact(String id) {
    switch (InteractionId.fromId(id)) {
      case InteractionId.librarianCounter:
        _openLibrarian();
      case InteractionId.myRoom:
        _openRest();
      case InteractionId.togetherRoom:
        _openRest(together: true);
      case InteractionId.exit:
        _leave();
      case final other?:
        _pushShopRoute(AppRoutes.routeFor(other));
      case null:
        break;
    }
  }

  void _pushShopRoute(String route) {
    _stopShopMongle();
    Navigator.of(context).pushNamed(route).whenComplete(() {
      if (mounted && _inside) _startShopMongle();
    });
  }

  void _openLibrarian() {
    if (_openingLibrarian) return;
    _openingLibrarian = true;
    _stopShopMongle();
    _scene(AudioScene.librarian);
    final requestId = newConversationRequestId();
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: AppRoutes.librarian),
            builder: (routeContext) => LibrarianPage(
              feelingOptions: {
                for (final value in EmotionTheme.values)
                  value.slug: value.label,
              },
              restGoalOptions: {
                for (final value in RestGoal.values) value.slug: value.label,
              },
              librarianAsset: _mongle,
              consentChanges: widget.privateData?.consentChanges,
              consentConfirmed: () =>
                  widget.privateData?.consentConfirmed == true,
              playSpeech: () =>
                  widget.audio?.play(
                    AudioChannel.voice,
                    'assets/audio/sfx/mongle_speech.wav',
                  ) ??
                  Future<void>.value(),
              stopSpeech: () =>
                  widget.audio?.stop(AudioChannel.voice) ??
                  Future<void>.value(),
              onSaveConversation: widget.privateData != null
                  ? (messages) => widget.privateData!.saveConversation(
                      requestId: requestId,
                      messages: messages,
                    )
                  : null,
              onRecommendationRequested: (feelingId, goalId) =>
                  _openRecommendation(
                    routeContext,
                    EmotionTheme.fromSlug(feelingId ?? ''),
                    RestGoal.fromSlug(goalId ?? ''),
                  ),
            ),
          ),
        )
        .whenComplete(() {
          _openingLibrarian = false;
          if (mounted && _inside) {
            _startShopMongle();
            _scene(AudioScene.shop);
          }
        });
  }

  void _openRecommendation(
    BuildContext from,
    EmotionTheme? theme,
    RestGoal? restGoal,
  ) {
    if (_openingRecommendation) return;
    _openingRecommendation = true;
    SfxScope.of(context).play(SfxId.bookPlace);
    final anotherBook = AnotherBookRequest();
    Navigator.of(from)
        .push(
          MaterialPageRoute<void>(
            settings: RouteSettings(
              name: AppRoutes.recommendation,
              arguments: anotherBook,
            ),
            builder: (routeContext) => RecommendationCatalogGate(
              catalog: widget.catalog,
              onReturnToShop: _returnToShop,
              builder: (_, books, catalogVersion) => RecommendationPage(
                books: books,
                catalogVersion: catalogVersion,
                theme: theme,
                restGoal: restGoal,
                onRest: _openRest,
                onReturnToShop: _returnToShop,
                history: widget.history,
                anotherBook: anotherBook,
                onOpenBookCard: (args) =>
                    Navigator.of(routeContext)
                        .pushNamed(AppRoutes.bookCard, arguments: args),
              ),
            ),
          ),
        )
        .whenComplete(() {
          _openingRecommendation = false;
          anotherBook.dispose();
        });
  }

  void _openRest({bool together = false}) {
    _stopShopMongle();
    // 휴식 화면이 음악·자연음을 직접 다룬다. 서점 BGM은 끄고 돌아오면 다시 튼다.
    _leaveScene();
    final audio =
        widget.audio ??
        AudioController({
          for (final channel in AudioChannel.values)
            channel: const SilentAudioPort(),
        });
    final route = MaterialPageRoute<void>(
      settings: RouteSettings(
        name: together ? AppRoutes.togetherRoom : AppRoutes.rest,
      ),
      builder: (_) => together
          ? TogetherPage(audio: audio, nickname: _entrance.nickname)
          : MyRoomPage(audio: audio),
    );
    Navigator.of(context).push(route).whenComplete(() async {
      // push 의 Future 는 pop 시작 시점에 끝난다. 휴식 화면의 dispose 가
      // 음악을 멈추기 전에 서점 BGM 을 틀면 곧바로 꺼지므로, 화면이 완전히
      // 사라진 뒤에 장면을 되돌린다.
      await _routeGone(route);
      if (mounted && _inside) {
        _startShopMongle();
        _scene(AudioScene.shop);
      }
      if (widget.audio == null) {
        unawaited(audio.disposeAudio().catchError((Object _) {}));
      }
    });
  }

  Future<void> _routeGone(ModalRoute<void> route) async {
    final animation = route.animation;
    if (animation != null && animation.status != AnimationStatus.dismissed) {
      final done = Completer<void>();
      void listener(AnimationStatus status) {
        if (status == AnimationStatus.dismissed && !done.isCompleted) {
          done.complete();
        }
      }

      animation.addStatusListener(listener);
      await done.future;
      animation.removeStatusListener(listener);
    }
    // 화면 위젯의 dispose 는 그 프레임에 일어나므로 프레임이 끝난 뒤로 미룬다.
    // (Timer 를 쓰지 않아 테스트에 대기 타이머가 남지 않는다.)
    final frame = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) => frame.complete());
    await frame.future;
  }

  void _scene(AudioScene scene) {
    final sceneAudio = widget.sceneAudio;
    if (sceneAudio != null) unawaited(sceneAudio.enter(scene));
  }

  void _leaveScene() {
    final sceneAudio = widget.sceneAudio;
    if (sceneAudio != null) unawaited(sceneAudio.leave());
  }

  void _returnToShop() =>
      Navigator.of(context).popUntil((route) => route.isFirst);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _inside
        ? AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: Stack(
              children: [
                Positioned.fill(
                  child: SpaceView(
                    viewModel: _space,
                    cameraZoom: _cameraZoom,
                    menuItems: const [
                      SpaceMenuItem(
                        interactionId: 'librarianCounter',
                        label: '몽글과 이야기',
                      ),
                      SpaceMenuItem(interactionId: 'myRoom', label: '나만의 방'),
                      SpaceMenuItem(
                        interactionId: 'togetherRoom',
                        label: '함께 듣는 방',
                      ),
                      SpaceMenuItem(
                        interactionId: 'emotionShelf',
                        label: '감정 서가',
                      ),
                      SpaceMenuItem(
                        interactionId: 'myBookshelf',
                        label: '나만의 책장',
                      ),
                      SpaceMenuItem(
                        interactionId: 'readingDesk',
                        label: '열람 책상',
                      ),
                      SpaceMenuItem(interactionId: 'exit', label: '퇴장'),
                    ],
                    onInteract: _interact,
                    backgroundAsset: _shop,
                    characterSprites: AppAssets.visitorSprites,
                    obstacleAssets: const {0: _counter},
                    sceneImages: [
                      SpaceSceneImage(
                        asset: _shopIdleFrames.first,
                        assetListenable: _shopMongleAsset,
                        worldRect: const Rect.fromLTWH(138.7, 280, 112.59, 154),
                      ),
                    ],
                  ),
                ),
                ShopAtmosphereOverlay(now: widget.clock),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Container(
                      height: MediaQuery.paddingOf(context).top + 96,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.ink.withValues(alpha: 0.78),
                            AppColors.ink.withValues(alpha: 0.4),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '포근문고',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  ShopAtmosphere.greetingFor(
                                    ShopAtmosphere.phaseAt(widget.clock()),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                _pushShopRoute(AppRoutes.bookSearch),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              minimumSize: const Size(64, 48),
                            ),
                            child: const Text('책 찾기'),
                          ),
                          IconButton(
                            tooltip: '설정',
                            onPressed: () => _pushShopRoute(AppRoutes.settings),
                            icon: const Icon(Icons.settings_outlined),
                            color: Colors.white,
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )
        : Stack(
            children: [
              // 승인 시안(A02)처럼 서점 배경을 흐리게 깔고 그 위를 갈색으로 누른다.
              Positioned.fill(
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                  child: const Image(
                    image: AssetImage(_shop),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              EntranceScreen(
                viewModel: _entrance,
                onEnter: _enter,
                onLogin: () => Navigator.of(context).pushNamed(AppRoutes.auth),
              ),
            ],
          ),
  );
}
