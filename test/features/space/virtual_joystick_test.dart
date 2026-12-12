import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/space/presentation/virtual_joystick.dart';

const _baseKey = Key('virtual_joystick');
const _knobKey = Key('virtual_joystick_knob');
const _visualKey = Key('virtual_joystick_visual');

/// 조이스틱을 120x120으로 가운데에 놓고 입력 기록을 돌려준다.
Future<List<Offset>> _pump(WidgetTester tester) async {
  final events = <Offset>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(child: VirtualJoystick(size: 120, onChanged: events.add)),
      ),
    ),
  );
  return events;
}

Offset _center(WidgetTester tester) => tester.getCenter(find.byKey(_baseKey));

void main() {
  testWidgets('has the requested size', (tester) async {
    await _pump(tester);

    expect(tester.getSize(find.byKey(_baseKey)), const Size(120, 120));
  });

  testWidgets('visual appears on touch and fades away after release', (
    tester,
  ) async {
    final events = await _pump(tester);
    expect(tester.widget<AnimatedOpacity>(find.byKey(_visualKey)).opacity, 0);

    final gesture = await tester.startGesture(_center(tester));
    await tester.pump(const Duration(milliseconds: 90));
    expect(tester.widget<AnimatedOpacity>(find.byKey(_visualKey)).opacity, 1);

    await gesture.moveTo(_center(tester) + const Offset(40, 0));
    await gesture.up();
    await tester.pump();
    expect(events.last, Offset.zero);
    expect(tester.widget<AnimatedOpacity>(find.byKey(_visualKey)).opacity, 0);
    await tester.pump(const Duration(milliseconds: 220));
    expect(tester.getCenter(find.byKey(_knobKey)), _center(tester));
  });

  testWidgets('backgrounding hides visual and releases held input', (
    tester,
  ) async {
    final events = await _pump(tester);
    final gesture = await tester.startGesture(_center(tester));
    await gesture.moveTo(_center(tester) + const Offset(40, 0));
    expect(events.last, isNot(Offset.zero));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(events.last, Offset.zero);
    expect(tester.widget<AnimatedOpacity>(find.byKey(_visualKey)).opacity, 0);
    await gesture.up();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('dragging right reports a unit vector to the right', (
    tester,
  ) async {
    final events = await _pump(tester);
    final c = _center(tester);

    final gesture = await tester.startGesture(c);
    await gesture.moveTo(c + const Offset(60, 0));

    expect(events.last.dx, closeTo(1, 1e-9));
    expect(events.last.dy, closeTo(0, 1e-9));
    await gesture.up();
  });

  testWidgets('partial deflection reports a proportional vector', (
    tester,
  ) async {
    final events = await _pump(tester);
    final c = _center(tester);

    final gesture = await tester.startGesture(c);
    await gesture.moveTo(c + const Offset(30, 0));

    expect(events.last.dx, closeTo(0.5, 1e-9));
    await gesture.up();
  });

  testWidgets('down on the screen is a positive y like the world', (
    tester,
  ) async {
    final events = await _pump(tester);
    final c = _center(tester);

    final gesture = await tester.startGesture(c);
    await gesture.moveTo(c + const Offset(0, 30));

    expect(events.last.dy, closeTo(0.5, 1e-9));
    await gesture.up();
  });

  testWidgets('clamps the vector length to one outside the base', (
    tester,
  ) async {
    final events = await _pump(tester);
    final c = _center(tester);

    final gesture = await tester.startGesture(c);
    await gesture.moveTo(c + const Offset(100, 100));

    expect(events.last.distance, closeTo(1, 1e-9));
    expect(events.last.dx, closeTo(events.last.dy, 1e-9));
    await gesture.up();
  });

  testWidgets('reports zero inside the dead zone', (tester) async {
    final events = await _pump(tester);
    final c = _center(tester);

    final gesture = await tester.startGesture(c);
    await gesture.moveTo(c + const Offset(3, 0));

    expect(events.last, Offset.zero);
    await gesture.up();
  });

  testWidgets('a touch down off center reports at once', (tester) async {
    final events = await _pump(tester);
    final c = _center(tester);

    final gesture = await tester.startGesture(c + const Offset(30, 0));

    expect(events.last.dx, closeTo(0.5, 1e-9));
    await gesture.up();
  });

  testWidgets('releasing reports zero', (tester) async {
    final events = await _pump(tester);
    final c = _center(tester);

    final gesture = await tester.startGesture(c);
    await gesture.moveTo(c + const Offset(60, 0));
    await gesture.up();

    expect(events.last, Offset.zero);
  });

  testWidgets('a cancelled touch reports zero', (tester) async {
    final events = await _pump(tester);
    final c = _center(tester);

    final gesture = await tester.startGesture(c);
    await gesture.moveTo(c + const Offset(60, 0));
    await gesture.cancel();

    expect(events.last, Offset.zero);
  });

  testWidgets('ignores a second finger while one is active', (tester) async {
    final events = await _pump(tester);
    final c = _center(tester);

    final first = await tester.startGesture(c, pointer: 1);
    await first.moveTo(c + const Offset(60, 0));
    final second = await tester.startGesture(
      c + const Offset(0, 40),
      pointer: 2,
    );
    await second.moveTo(c + const Offset(0, 60));

    expect(events.last.dx, closeTo(1, 1e-9));
    expect(events.last.dy, closeTo(0, 1e-9));

    await second.up();
    expect(events.last.dx, closeTo(1, 1e-9)); // 두 번째 손가락을 떼도 첫 입력 유지
    await first.up();
    expect(events.last, Offset.zero);
  });

  testWidgets('the knob follows the finger and returns to the center', (
    tester,
  ) async {
    await _pump(tester);
    final c = _center(tester);
    expect(tester.getCenter(find.byKey(_knobKey)), c);

    final gesture = await tester.startGesture(c);
    await gesture.moveTo(c + const Offset(60, 0));
    await tester.pump();
    final moved = tester.getCenter(find.byKey(_knobKey));
    expect(moved.dx, greaterThan(c.dx + 10));
    expect(moved.dy, closeTo(c.dy, 1e-9));

    await gesture.up();
    await tester.pump();
    expect(tester.getCenter(find.byKey(_knobKey)), c);
  });

  testWidgets('is labelled for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    expect(find.bySemanticsLabel('이동 조이스틱'), findsOneWidget);
    semantics.dispose();
  });
}
