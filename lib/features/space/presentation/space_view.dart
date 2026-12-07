import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../app/theme.dart';
import '../../../shared/audio/sfx_id.dart';
import '../../../shared/audio/sfx_scope.dart';
import '../domain/depth.dart';
import '../domain/world_point.dart';
import '../domain/world_viewport.dart';
import '../domain/space_layout.dart';
import '../domain/space_movement.dart';
import 'character_sprites.dart';
import 'space_view_model.dart';
import 'virtual_joystick.dart';

/// 하단 직접 메뉴의 항목. [interactionId]는 공간의 접근 영역 ID와 같다.
class SpaceMenuItem {
  const SpaceMenuItem({required this.interactionId, required this.label});

  final String interactionId;
  final String label;
}

/// 공간에 쓰는 아트 에셋. 모두 선택이며, 없으면 플레이스홀더를 그린다.
class SpaceArt {
  const SpaceArt({this.background, this.character});

  /// 월드 영역을 채우는 배경 이미지(cover).
  final String? background;

  /// 내 캐릭터 이미지. 방향별 프레임이 없으면 모든 방향에 같은 이미지를 쓴다.
  final String? character;
}

class SpaceSceneImage {
  const SpaceSceneImage({required this.asset, required this.worldRect});

  final String asset;
  final Rect worldRect;
}

/// 원근 배율 범위. 최종 값은 디자인 확인 후 정하는 **임시 값**이다.
const _depthScaleAtBack = 0.8;
const _depthScaleAtFront = 1.25;

/// 발걸음 소리 간격(초). 걷기 프레임 한 걸음에 맞춘 **임시 값**이다.
const _stepSeconds = 0.4;

/// 캐릭터 그림의 너비를 충돌 지름의 몇 배로 그릴지. 충돌 크기는 그대로 두고
/// 배경 비율에 맞게 그림만 키운다(프레임 비율 2:3). 최종 값은 디자인 확인 후
/// 정하는 **임시 값**이다.
const _characterVisualWidthFactor = 1.5;

/// 2.5D 서점 공간 화면(플레이스홀더 레이어).
///
/// 배경·가구·캐릭터는 분리된 위젯 레이어이고 최종 아트 에셋으로 교체할 수 있다.
/// 월드는 [SpaceViewModel]의 레이아웃 크기를 균일 스케일과 letterbox로 맞추며,
/// 가구와 캐릭터는 발 y 기준으로 깊이 정렬해 그린다. 바닥 터치·조이스틱으로
/// 이동하고, 하단 직접 메뉴는 이동 가능 여부와 무관하게 항상 접근을 제공한다.
///
/// [viewModel]은 호출 측이 소유한다(이 위젯은 dispose하지 않는다).
class SpaceView extends StatefulWidget {
  const SpaceView({
    required this.viewModel,
    required this.menuItems,
    required this.onInteract,
    this.art,
    this.backgroundAsset,
    this.characterAsset,
    this.characterSprites,
    this.obstacleAssets = const {},
    this.sceneImages = const [],
    this.cameraZoom = 1.0,
    super.key,
  }) : assert(cameraZoom > 0);

  /// 카메라 확대 배율. 1이면 월드 전체를 한 화면에 맞추고, 1보다 크면 캐릭터를
  /// 따라가며 월드를 확대해 보여 준다.
  final double cameraZoom;

  /// 배경·캐릭터 아트. null이면 플레이스홀더.
  final SpaceArt? art;

  final SpaceViewModel viewModel;

  /// 직접 메뉴 항목. 같은 ID의 접근 영역 안에서는 상호작용 버튼의 이름으로도 쓴다.
  final List<SpaceMenuItem> menuItems;

  /// 접근 영역 ID를 받는다. 라우트 연결은 호출 측이 한다.
  final ValueChanged<String> onInteract;
  final String? backgroundAsset;
  final String? characterAsset;

  /// 방향별 대기·걷기 프레임. 주면 [characterAsset]·[SpaceArt.character]보다
  /// 우선하며, 서 있을 땐 대기 프레임, 걸을 땐 걷기 프레임을 그린다.
  final CharacterSprites? characterSprites;
  final Map<int, String> obstacleAssets;
  final List<SpaceSceneImage> sceneImages;

  @override
  State<SpaceView> createState() => _SpaceViewState();
}

class _SpaceViewState extends State<SpaceView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _menuOpen = false;

  late final Ticker _ticker;
  bool? _tickerEnabled;
  int _lastStep = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker((elapsed) {
      widget.viewModel.tick(elapsed);
      _footstep();
    })..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 다른 화면이 위를 덮어 ticker가 멈추면 눌린 입력이 남지 않게 푼다.
    final enabled = TickerMode.valuesOf(context).enabled;
    if (_tickerEnabled == true && !enabled) widget.viewModel.onAppInactive();
    _tickerEnabled = enabled;
  }

  @override
  void didUpdateWidget(SpaceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.onAppInactive();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) widget.viewModel.onAppInactive();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  /// 걷는 동안 [_stepSeconds]마다 발걸음 소리를 요청한다. 서면 처음부터 다시 센다.
  void _footstep() {
    final vm = widget.viewModel;
    if (!vm.isMoving) {
      _lastStep = 0;
      return;
    }
    final step = (vm.walkSeconds / _stepSeconds).floor();
    if (step > _lastStep) {
      SfxScope.of(context).play(SfxId.footstep);
    }
    _lastStep = step;
  }

  void _onTap(Offset local, WorldViewport viewport) {
    final world = viewport.screenToWorld(ScreenPoint(local.dx, local.dy));
    if (!viewport.containsWorld(world)) return; // letterbox 여백
    widget.viewModel.walkTo(world);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final layout = vm.movement.layout;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (!size.width.isFinite ||
            !size.height.isFinite ||
            size.width <= 0 ||
            size.height <= 0) {
          return const SizedBox.shrink();
        }
        return ListenableBuilder(
          listenable: vm,
          builder: (context, _) => _scene(vm, layout, size),
        );
      },
    );
  }

  Widget _scene(SpaceViewModel vm, SpaceLayout layout, Size size) {
    final viewport = widget.cameraZoom == 1
        ? WorldViewport(worldSize: layout.worldSize, viewportSize: size)
        : WorldViewport.following(
            worldSize: layout.worldSize,
            viewportSize: size,
            focus: vm.position,
            zoom: widget.cameraZoom,
          );
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) => _onTap(details.localPosition, viewport),
              child: const ColoredBox(color: AppColors.deepWood),
            ),
          ),
          Positioned.fromRect(
            rect: viewport.worldRectOnScreen,
            child: IgnorePointer(
              child: widget.backgroundAsset == null
                  ? _floor()
                  : Image.asset(widget.backgroundAsset!, fit: BoxFit.cover),
            ),
          ),
          for (final image in widget.sceneImages) _sceneImage(image, viewport),
          for (final zone in layout.zones)
            _zoneRing(
              zone.interactionId,
              zone.center,
              zone.interactionRadius,
              viewport,
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: Stack(
                key: const Key('space_entities'),
                children: _entities(viewport),
              ),
            ),
          ),
          _overlay(),
        ],
      ),
    );
  }

  Widget _floor() {
    final background = widget.art?.background;
    if (background == null) return _Floor();
    return Image.asset(
      background,
      key: const Key('space_background_art'),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _Floor(),
    );
  }

  Widget _sceneImage(SpaceSceneImage image, WorldViewport viewport) {
    final topLeft = viewport.worldToScreen(
      WorldPoint(image.worldRect.left, image.worldRect.top),
    );
    return Positioned(
      left: topLeft.dx,
      top: topLeft.dy,
      width: viewport.worldToScreenLength(image.worldRect.width),
      height: viewport.worldToScreenLength(image.worldRect.height),
      child: IgnorePointer(child: Image.asset(image.asset, fit: BoxFit.fill)),
    );
  }

  Widget _zoneRing(
    String id,
    WorldPoint center,
    double radius,
    WorldViewport viewport,
  ) {
    final c = viewport.worldToScreen(center);
    final r = viewport.worldToScreenLength(radius);
    return Positioned(
      key: Key('space_zone_$id'),
      left: c.dx - r,
      top: c.dy - r,
      width: r * 2,
      height: r * 2,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.softSage.withValues(alpha: 0.6),
              width: 2,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _entities(WorldViewport viewport) {
    final vm = widget.viewModel;
    final layout = vm.movement.layout;
    final entities = <_Entity>[
      for (var i = 0; i < layout.obstacles.length; i++)
        _Entity(
          footY: layout.obstacles[i].bottom,
          order: 0,
          widget: _obstacle(i, layout.obstacles[i], viewport),
        ),
      _Entity(footY: vm.position.y, order: 1, widget: _character(viewport)),
    ];
    return [
      for (final e in sortByDepth(
        entities,
        footY: (e) => e.footY,
        tieBreak: (e) => e.order,
      ))
        e.widget,
    ];
  }

  Widget _obstacle(int index, Rect rect, WorldViewport viewport) {
    final topLeft = viewport.worldToScreen(WorldPoint(rect.left, rect.top));
    return Positioned(
      key: Key('space_obstacle_$index'),
      left: topLeft.dx,
      top: topLeft.dy,
      width: viewport.worldToScreenLength(rect.width),
      height: viewport.worldToScreenLength(rect.height),
      child: widget.obstacleAssets[index] == null
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.naturalWood,
                borderRadius: BorderRadius.circular(AppRadii.medium / 2),
                border: Border.all(color: AppColors.deepWood, width: 2),
              ),
            )
          : Image.asset(widget.obstacleAssets[index]!, fit: BoxFit.fill),
    );
  }

  Widget _character(WorldViewport viewport) {
    final vm = widget.viewModel;
    final layout = vm.movement.layout;
    final scale = depthScale(
      footY: vm.position.y,
      worldHeight: layout.worldSize.height,
      minScale: _depthScaleAtBack,
      maxScale: _depthScaleAtFront,
    );
    final diameter =
        viewport.worldToScreenLength(vm.movement.radius * 2) * scale;
    final width = diameter * _characterVisualWidthFactor;
    final height = width * 1.5;
    final foot = viewport.worldToScreen(vm.position);
    return Positioned(
      key: const Key('space_character'),
      left: foot.dx - width / 2,
      top: foot.dy + diameter / 2 - height,
      width: width,
      height: height,
      child: Semantics(label: '내 캐릭터', child: _characterBody(diameter)),
    );
  }

  Widget _characterBody(double diameter) {
    final vm = widget.viewModel;
    final sprites = widget.characterSprites;
    final art = sprites != null
        ? sprites.frameFor(
            facing: vm.heading.sprite,
            moving: vm.isMoving,
            walkSeconds: vm.walkSeconds,
          )
        : widget.characterAsset ?? widget.art?.character;
    if (art != null) {
      return ExcludeSemantics(
        child: Image.asset(
          art,
          key: const Key('space_character_art'),
          fit: BoxFit.contain,
          alignment: Alignment.bottomCenter,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _characterPlaceholder(vm, diameter),
        ),
      );
    }
    return _characterPlaceholder(vm, diameter);
  }

  Widget _characterPlaceholder(SpaceViewModel vm, double diameter) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.warmBrown,
          borderRadius: BorderRadius.circular(diameter / 2),
          border: Border.all(color: AppColors.deepWood, width: 2),
        ),
        child: _facingMark(vm.facing, diameter),
      );

  /// 바라보는 방향을 알려 주는 임시 표시. 위쪽(등을 보임)은 표시가 없다.
  Widget _facingMark(Facing facing, double diameter) {
    final alignment = switch (facing) {
      Facing.down => const Alignment(0, -0.5),
      Facing.left => const Alignment(-0.6, -0.5),
      Facing.right => const Alignment(0.6, -0.5),
      Facing.up => null,
    };
    if (alignment == null) return const SizedBox.shrink();
    return Align(
      alignment: alignment,
      child: Container(
        key: Key('space_facing_${facing.name}'),
        width: diameter * 0.22,
        height: diameter * 0.22,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.cream,
        ),
      ),
    );
  }

  Widget _overlay() => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            VirtualJoystick(onChanged: widget.viewModel.setJoystick),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ListenableBuilder(
                    listenable: widget.viewModel,
                    builder: (context, _) => _interactButton(),
                  ),
                  if (_menuOpen)
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: AppSpacing.small,
                      runSpacing: AppSpacing.small,
                      children: [
                        for (final item in widget.menuItems)
                          FilledButton.tonal(
                            key: Key('space_menu_${item.interactionId}'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                            ),
                            onPressed: () {
                              setState(() => _menuOpen = false);
                              widget.onInteract(item.interactionId);
                            },
                            child: Text(item.label),
                          ),
                      ],
                    ),
                  if (_menuOpen) const SizedBox(height: AppSpacing.small),
                  FilledButton.tonalIcon(
                    key: const Key('space_menu_toggle'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () => setState(() => _menuOpen = !_menuOpen),
                    icon: Icon(_menuOpen ? Icons.close : Icons.menu),
                    label: Text(_menuOpen ? '닫기' : '메뉴'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _interactButton() {
    final id = widget.viewModel.nearbyInteractionId;
    final item = widget.menuItems
        .where((item) => item.interactionId == id)
        .firstOrNull;
    if (item == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.small),
      child: FilledButton(
        key: const Key('space_interact_button'),
        style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
        onPressed: () => widget.onInteract(item.interactionId),
        child: Text(item.label),
      ),
    );
  }
}

class _Entity {
  const _Entity({
    required this.footY,
    required this.order,
    required this.widget,
  });

  final double footY;
  final int order;
  final Widget widget;
}

/// 바닥·벽 플레이스홀더. 최종 배경 에셋으로 교체한다.
class _Floor extends StatelessWidget {
  const _Floor();
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.cream, Color(0xFFE6D3B8)],
      ),
    ),
  );
}
