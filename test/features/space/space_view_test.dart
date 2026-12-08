import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/domain/space_layout.dart';
import 'package:pogeunmungo/features/space/domain/space_movement.dart';
import 'package:pogeunmungo/features/space/domain/world_point.dart';
import 'package:pogeunmungo/features/space/domain/world_viewport.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';
import 'package:pogeunmungo/features/space/presentation/space_view_model.dart';

const _worldSize = Size(200, 400);

SpaceViewModel _viewModel({WorldPoint start = const WorldPoint(40, 60)}) =>
    SpaceViewModel(
      movement: SpaceMovement(
        layout: SpaceLayout(
          worldSize: _worldSize,
          obstacles: const [Rect.fromLTRB(60, 150, 140, 250)],
          zones: const [
            InteractionZone(
              interactionId: 'librarianCounter',
              center: WorldPoint(100, 120),
              interactionRadius: 40,
            ),
            InteractionZone(
              interactionId: 'myBookshelf',
              center: WorldPoint(30, 300),
              interactionRadius: 30,
            ),
          ],
        ),
        start: start,
        radius: 10,
        speed: 100,
      ),
    );

const _menu = [
  SpaceMenuItem(interactionId: 'librarianCounter', label: '사서'),
  SpaceMenuItem(interactionId: 'myBookshelf', label: '책장'),
];

Future<void> _setSize(WidgetTester tester, double w, double h) async {
  tester.view.physicalSize = Size(w, h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _pump(
  WidgetTester tester,
  SpaceViewModel vm, {
  ValueChanged<String>? onInteract,
  Size size = const Size(390, 844),
}) async {
  await _setSize(tester, size.width, size.height);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SpaceView(
          viewModel: vm,
          menuItems: _menu,
          onInteract: onInteract ?? (_) {},
        ),
      ),
    ),
  );
}

/// [frames]프레임을 [step]씩 진행한다.
Future<void> _run(
  WidgetTester tester, {
  int frames = 40,
  Duration step = const Duration(milliseconds: 50),
}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(step);
  }
}

WorldViewport _viewport(WidgetTester tester) => WorldViewport(
  worldSize: _worldSize,
  viewportSize: tester.getSize(find.byType(SpaceView)),
);

Offset _screenOf(WidgetTester tester, WorldPoint p) {
  final s = _viewport(tester).worldToScreen(p);
  return tester.getTopLeft(find.byType(SpaceView)) + Offset(s.dx, s.dy);
}

const _joystickKey = Key('virtual_joystick');
const _characterKey = Key('space_character');
const _entitiesKey = Key('space_entities');

void main() {
  group('layout', () {
    for (final size in const [
      Size(320, 480),
      Size(390, 844),
      Size(430, 932),
      Size(844, 390),
      Size(1024, 768),
    ]) {
      testWidgets('builds without overflow at $size', (tester) async {
        final vm = _viewModel();
        await _pump(tester, vm, size: size);

        expect(tester.takeException(), isNull);
        expect(find.byKey(_characterKey), findsOneWidget);
        expect(find.byKey(_joystickKey), findsOneWidget);
        // 메뉴를 펼친 상태가 가장 넓다. 접힌 상태와 펼친 상태 모두 넘치지 않아야 한다.
        expect(find.byKey(const Key('space_menu_toggle')), findsOneWidget);
        await tester.tap(find.byKey(const Key('space_menu_toggle')));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('사서'), findsOneWidget);
        expect(find.text('책장'), findsOneWidget);
      });
    }

    testWidgets('keeps the world aspect ratio with bars (letterbox)', (
      tester,
    ) async {
      final vm = _viewModel();
      await _pump(tester, vm);

      final viewport = _viewport(tester);
      final rect = viewport.worldRectOnScreen;

      expect(rect.width / rect.height, closeTo(200 / 400, 1e-9));
      expect(rect.top, greaterThan(0));
    });

    testWidgets('interaction zones remain usable without visible rings', (
      tester,
    ) async {
      await _pump(tester, _viewModel(start: const WorldPoint(100, 100)));
      expect(
        find.byKey(const Key('space_zone_librarianCounter')),
        findsNothing,
      );
      expect(find.byKey(const Key('space_interact_button')), findsOneWidget);
    });

    testWidgets('builds nothing for an empty area without throwing', (
      tester,
    ) async {
      final vm = _viewModel();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox.shrink(
              child: SpaceView(
                viewModel: vm,
                menuItems: _menu,
                onInteract: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('tap to move', () {
    testWidgets('walks toward the tapped floor point and arrives', (
      tester,
    ) async {
      final vm = _viewModel();
      await _pump(tester, vm);

      await tester.tapAt(_screenOf(tester, const WorldPoint(150, 80)));
      await _run(tester, frames: 60);

      expect(vm.position.x, closeTo(150, 1e-6));
      expect(vm.position.y, closeTo(80, 1e-6));
    });

    testWidgets('ignores a tap in the letterbox bar', (tester) async {
      final vm = _viewModel();
      await _pump(tester, vm);

      await tester.tapAt(const Offset(200, 5));
      await _run(tester, frames: 5);

      expect(vm.target, isNull);
      expect(vm.position, const WorldPoint(40, 60));
    });

    testWidgets('ignores a tap on furniture', (tester) async {
      final vm = _viewModel();
      await _pump(tester, vm);

      await tester.tapAt(_screenOf(tester, const WorldPoint(100, 200)));
      await _run(tester, frames: 5);

      expect(vm.target, isNull);
    });
  });

  group('joystick', () {
    testWidgets('dragging moves the character and releasing stops it', (
      tester,
    ) async {
      final vm = _viewModel();
      await _pump(tester, vm);
      final c = tester.getCenter(find.byKey(_joystickKey));

      final gesture = await tester.startGesture(c);
      await gesture.moveTo(c + const Offset(60, 0));
      await _run(tester, frames: 10);

      expect(vm.position.x, greaterThan(60));
      expect(vm.facing, Facing.right);

      await gesture.up();
      await tester.pump();
      final stopped = vm.position;
      await _run(tester, frames: 10);

      expect(vm.position, stopped);
    });
  });

  group('interaction', () {
    testWidgets('shows no interact button away from every zone', (
      tester,
    ) async {
      await _pump(tester, _viewModel());

      expect(find.byKey(const Key('space_interact_button')), findsNothing);
    });

    testWidgets('shows the interact button near a zone and reports its id', (
      tester,
    ) async {
      final taps = <String>[];
      await _pump(
        tester,
        _viewModel(start: const WorldPoint(100, 100)),
        onInteract: taps.add,
      );

      final button = find.byKey(const Key('space_interact_button'));
      expect(button, findsOneWidget);
      expect(
        find.descendant(of: button, matching: find.text('사서')),
        findsOneWidget,
      );

      await tester.tap(button);
      expect(taps, ['librarianCounter']);
    });

    testWidgets('the button appears when the character walks into a zone', (
      tester,
    ) async {
      final vm = _viewModel(start: const WorldPoint(100, 40));
      await _pump(tester, vm);
      expect(find.byKey(const Key('space_interact_button')), findsNothing);

      vm.setJoystick(const Offset(0, 1));
      await _run(tester, frames: 12);
      await tester.pump();

      expect(find.byKey(const Key('space_interact_button')), findsOneWidget);
    });

    testWidgets('direct menu reaches every place without moving', (
      tester,
    ) async {
      final taps = <String>[];
      await _pump(tester, _viewModel(), onInteract: taps.add);

      await tester.tap(find.byKey(const Key('space_menu_toggle')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('space_menu_myBookshelf')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('space_menu_toggle')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('space_menu_librarianCounter')));

      expect(taps, ['myBookshelf', 'librarianCounter']);
    });

    testWidgets('menu starts collapsed so it does not cover the floor', (
      tester,
    ) async {
      await _pump(tester, _viewModel());

      expect(find.byKey(const Key('space_menu_toggle')), findsOneWidget);
      expect(find.byKey(const Key('space_menu_myBookshelf')), findsNothing);

      await tester.tap(find.byKey(const Key('space_menu_toggle')));
      await tester.pump();
      expect(find.byKey(const Key('space_menu_myBookshelf')), findsOneWidget);

      await tester.tap(find.byKey(const Key('space_menu_toggle')));
      await tester.pump();
      expect(find.byKey(const Key('space_menu_myBookshelf')), findsNothing);
    });

    testWidgets('choosing a menu item closes the menu', (tester) async {
      await _pump(tester, _viewModel());
      await tester.tap(find.byKey(const Key('space_menu_toggle')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('space_menu_myBookshelf')));
      await tester.pump();

      expect(find.byKey(const Key('space_menu_myBookshelf')), findsNothing);
    });
  });

  group('lifecycle', () {
    testWidgets('releases input when the app is paused', (tester) async {
      final vm = _viewModel();
      await _pump(tester, vm);
      final c = tester.getCenter(find.byKey(_joystickKey));
      final gesture = await tester.startGesture(c);
      await gesture.moveTo(c + const Offset(60, 0));
      await _run(tester, frames: 3);
      expect(vm.joystick, isNot(Offset.zero));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      expect(vm.joystick, Offset.zero);
      final stopped = vm.position;
      await _run(tester, frames: 10);
      expect(vm.position, stopped);
      await gesture.up();
    });

    testWidgets('releases input when its tickers are muted', (tester) async {
      final vm = _viewModel()..setJoystick(const Offset(1, 0));
      Widget app({required bool enabled}) => MaterialApp(
        home: Scaffold(
          body: TickerMode(
            enabled: enabled,
            child: SpaceView(
              viewModel: vm,
              menuItems: _menu,
              onInteract: (_) {},
            ),
          ),
        ),
      );
      await _setSize(tester, 390, 844);
      await tester.pumpWidget(app(enabled: true));

      await tester.pumpWidget(app(enabled: false));

      expect(vm.joystick, Offset.zero);
    });

    testWidgets('can be removed without errors and leaves the view model', (
      tester,
    ) async {
      final vm = _viewModel();
      await _pump(tester, vm);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
      vm.setJoystick(const Offset(1, 0)); // 호출 측이 소유하므로 계속 쓸 수 있다
      expect(vm.joystick, const Offset(1, 0));
    });
  });

  group('character', () {
    testWidgets('is drawn behind furniture that is in front of it', (
      tester,
    ) async {
      await _pump(tester, _viewModel(start: const WorldPoint(100, 60)));

      final keys = tester
          .widget<Stack>(find.byKey(_entitiesKey))
          .children
          .map((w) => w.key)
          .toList();

      expect(
        keys.indexOf(_characterKey),
        lessThan(keys.indexOf(const Key('space_obstacle_0'))),
      );
    });

    testWidgets('is drawn in front of furniture that is behind it', (
      tester,
    ) async {
      await _pump(tester, _viewModel(start: const WorldPoint(100, 300)));

      final keys = tester
          .widget<Stack>(find.byKey(_entitiesKey))
          .children
          .map((w) => w.key)
          .toList();

      expect(
        keys.indexOf(_characterKey),
        greaterThan(keys.indexOf(const Key('space_obstacle_0'))),
      );
    });

    testWidgets('changes its draw order as it walks past the furniture', (
      tester,
    ) async {
      final vm = _viewModel(start: const WorldPoint(40, 200));
      await _pump(tester, vm);
      int order() => tester
          .widget<Stack>(find.byKey(_entitiesKey))
          .children
          .map((w) => w.key)
          .toList()
          .indexOf(_characterKey);
      final before = order();

      vm.setJoystick(const Offset(0, 1));
      await _run(tester, frames: 30);
      await tester.pump();

      expect(vm.position.y, greaterThan(250));
      expect(order(), isNot(before));
    });

    testWidgets('is smaller at the back of the room than at the front', (
      tester,
    ) async {
      await _pump(tester, _viewModel(start: const WorldPoint(100, 40)));
      final back = tester.getSize(find.byKey(_characterKey)).width;

      await _pump(tester, _viewModel(start: const WorldPoint(100, 360)));
      final front = tester.getSize(find.byKey(_characterKey)).width;

      expect(back, lessThan(front));
    });

    testWidgets('stands with its feet at the world position', (tester) async {
      final vm = _viewModel(start: const WorldPoint(100, 300));
      await _pump(tester, vm);

      final foot = _screenOf(tester, const WorldPoint(100, 300));
      final box = tester.getRect(find.byKey(_characterKey));

      expect(box.center.dx, closeTo(foot.dx, 1e-6));
      expect(box.bottom, greaterThan(foot.dy));
      expect(box.top, lessThan(foot.dy));
    });

    testWidgets('shows which way it faces', (tester) async {
      final vm = _viewModel(start: const WorldPoint(100, 60));
      await _pump(tester, vm);
      expect(find.byKey(const Key('space_facing_down')), findsOneWidget);

      vm.setJoystick(const Offset(-1, 0));
      await _run(tester, frames: 3);
      await tester.pump();

      expect(find.byKey(const Key('space_facing_left')), findsOneWidget);
      expect(find.byKey(const Key('space_facing_down')), findsNothing);
    });
  });
}
