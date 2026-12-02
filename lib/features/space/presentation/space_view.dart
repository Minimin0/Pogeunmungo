import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../app/theme.dart';
import '../domain/depth.dart';
import '../domain/world_point.dart';
import '../domain/world_viewport.dart';
import '../domain/space_movement.dart';
import 'space_view_model.dart';
import 'virtual_joystick.dart';

/// 하단 직접 메뉴의 항목. [interactionId]는 공간의 접근 영역 ID와 같다.
class SpaceMenuItem {
  const SpaceMenuItem({required this.interactionId, required this.label});

  final String interactionId;
  final String label;
}

class SpaceSceneImage {
  const SpaceSceneImage({required this.asset, required this.worldRect});

  final String asset;
  final Rect worldRect;
}

/// 원근 배율 범위. 최종 값은 디자인 확인 후 정하는 **임시 값**이다.
const _depthScaleAtBack = 0.85;
const _depthScaleAtFront = 1.15;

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
    this.backgroundAsset,
    this.characterAsset,
    this.obstacleAssets = const {},
    this.sceneImages = const [],
    super.key,
  });

  final SpaceViewModel viewModel;

  /// 직접 메뉴 항목. 같은 ID의 접근 영역 안에서는 상호작용 버튼의 이름으로도 쓴다.
  final List<SpaceMenuItem> menuItems;

  /// 접근 영역 ID를 받는다. 라우트 연결은 호출 측이 한다.
  final ValueChanged<String> onInteract;
  final String? backgroundAsset;
  final String? characterAsset;
  final Map<int, String> obstacleAssets;
  final List<SpaceSceneImage> sceneImages;

  @override
  State<SpaceView> createState() => _SpaceViewState();
}

class _SpaceViewState extends State<SpaceView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  bool? _tickerEnabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker((elapsed) => widget.viewModel.tick(elapsed))
      ..start();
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
        final viewport = WorldViewport(
          worldSize: layout.worldSize,
          viewportSize: size,
        );
        return Stack(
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
                    ? const _Floor()
                    : Image.asset(widget.backgroundAsset!, fit: BoxFit.cover),
              ),
            ),
            for (final image in widget.sceneImages)
              _sceneImage(image, viewport),
            for (final zone in layout.zones)
              _zoneRing(
                zone.interactionId,
                zone.center,
                zone.interactionRadius,
                viewport,
              ),
            Positioned.fill(
              child: IgnorePointer(
                child: ListenableBuilder(
                  listenable: vm,
                  builder: (context, _) => Stack(
                    key: const Key('space_entities'),
                    children: _entities(viewport),
                  ),
                ),
              ),
            ),
            _overlay(),
          ],
        );
      },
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
    final height = diameter * 1.8;
    final foot = viewport.worldToScreen(vm.position);
    return Positioned(
      key: const Key('space_character'),
      left: foot.dx - diameter / 2,
      top: foot.dy + diameter / 2 - height,
      width: diameter,
      height: height,
      child: Semantics(
        label: '내 캐릭터',
        child: widget.characterAsset == null
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.warmBrown,
                  borderRadius: BorderRadius.circular(diameter / 2),
                  border: Border.all(color: AppColors.deepWood, width: 2),
                ),
                child: _facingMark(vm.facing, diameter),
              )
            : Image.asset(widget.characterAsset!, fit: BoxFit.fill),
      ),
    );
  }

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
                          onPressed: () =>
                              widget.onInteract(item.interactionId),
                          child: Text(item.label),
                        ),
                    ],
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
