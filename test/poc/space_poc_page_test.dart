import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/poc/space/space_poc_page.dart';

void main() {
  testWidgets('joystick, floor tap, blocked tap and disposal', (tester) async {
    tester.view.physicalSize = const Size(640, 960);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: SpacePocPage()));
    final initial = tester
        .widget<Text>(find.byKey(const Key('space-position')))
        .data;

    final stick = find.byKey(const Key('space-joystick'));
    await tester.ensureVisible(stick);
    final gesture = await tester.startGesture(tester.getCenter(stick));
    await gesture.moveBy(const Offset(35, 0));
    await gesture.moveBy(const Offset(5, 0));
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(
      tester.widget<Text>(find.byKey(const Key('space-position'))).data,
      isNot(initial),
    );
    await gesture.up();
    await tester.pump();
    final stopped = tester
        .widget<Text>(find.byKey(const Key('space-position')))
        .data;
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.widget<Text>(find.byKey(const Key('space-position'))).data,
      stopped,
    );

    final floor = find.byKey(const Key('space-floor'));
    await tester.ensureVisible(floor);
    final bounds = tester.getRect(floor);
    await tester.tapAt(
      bounds.topLeft + Offset(bounds.width * 0.3, bounds.height * 0.38),
    );
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('space-position'))).data,
      stopped,
    ); // Shelf is blocked.
    await tester.tapAt(
      bounds.topLeft + Offset(bounds.width * 0.5, bounds.height * 0.65),
    );
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(
      tester.widget<Text>(find.byKey(const Key('space-position'))).data,
      isNot(stopped),
    );
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('avatar depth order changes across furniture', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SpacePocPage()));
    final floor = find.byKey(const Key('space-floor'));
    Stack stack() => tester.widget<GestureDetector>(floor).child! as Stack;
    int indexOf(String key) =>
        stack().children.indexWhere((child) => child.key == Key(key));
    expect(indexOf('avatar-layer'), greaterThan(indexOf('furniture-책장')));
    final bounds = tester.getRect(floor);
    await tester.tapAt(
      bounds.topLeft + Offset(bounds.width * 0.5, bounds.height * 0.2),
    );
    await tester.pump();
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(indexOf('avatar-layer'), lessThan(indexOf('furniture-책장')));
    expect(find.text('사서 상호작용'), findsOneWidget);
    await tester.ensureVisible(find.text('사서 상호작용'));
    await tester.tap(find.text('사서 상호작용'));
    await tester.pump();
    expect(find.text('사서 상호작용 확인'), findsOneWidget);
  });
}
