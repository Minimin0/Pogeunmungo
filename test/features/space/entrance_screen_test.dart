import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/theme.dart';
import 'package:pogeunmungo/features/space/domain/guest_nickname.dart';
import 'package:pogeunmungo/features/space/presentation/entrance_screen.dart';
import 'package:pogeunmungo/features/space/presentation/entrance_view_model.dart';

const _enterKey = Key('entrance_enter');
const _loginKey = Key('entrance_login');
const _rerollKey = Key('entrance_reroll');
const _nicknameKey = Key('entrance_nickname');

EntranceViewModel _vm() =>
    EntranceViewModel(generator: GuestNicknameGenerator(random: Random(3)));

Future<void> _pump(
  WidgetTester tester,
  EntranceViewModel vm, {
  ValueChanged<String>? onEnter,
  VoidCallback? onLogin,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: EntranceScreen(
          viewModel: vm,
          onEnter: onEnter ?? (_) {},
          onLogin: onLogin ?? () {},
        ),
      ),
    ),
  );
}

String _shownNickname(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(_nicknameKey)).data!;

void main() {
  testWidgets('shows the title, tagline, nickname and the notices', (
    tester,
  ) async {
    final vm = _vm();
    await _pump(tester, vm);

    expect(find.text('포근문고'), findsOneWidget);
    expect(find.text('마음이 지친 날, 책 한 권이 먼저 다가오는 곳.'), findsOneWidget);
    expect(_shownNickname(tester), vm.nickname);
    expect(find.text('로그인하지 않아도 모두 이용할 수 있어요.'), findsOneWidget);
    expect(find.text('포근문고는 전문 상담이나 의료 서비스가 아니에요.'), findsOneWidget);
    expect(find.byKey(_enterKey), findsOneWidget);
    expect(find.byKey(_loginKey), findsOneWidget);
  });

  testWidgets('entering reports the shown nickname once', (tester) async {
    final vm = _vm();
    final entered = <String>[];
    await _pump(tester, vm, onEnter: entered.add);
    final nickname = vm.nickname;

    await tester.tap(find.byKey(_enterKey));
    await tester.pump();
    await tester.tap(find.byKey(_enterKey), warnIfMissed: false);
    await tester.pump();

    expect(entered, [nickname]);
  });

  testWidgets('the enter button is disabled after entering', (tester) async {
    final vm = _vm();
    await _pump(tester, vm);

    await tester.tap(find.byKey(_enterKey));
    await tester.pump();

    final button = tester.widget<FilledButton>(
      find.descendant(
        of: find.byKey(_enterKey),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('rerolling shows and enters with the new nickname', (
    tester,
  ) async {
    final vm = _vm();
    final entered = <String>[];
    await _pump(tester, vm, onEnter: entered.add);
    final before = _shownNickname(tester);

    await tester.tap(find.byKey(_rerollKey));
    await tester.pump();

    final after = _shownNickname(tester);
    expect(after, isNot(before));
    expect(after, vm.nickname);

    await tester.tap(find.byKey(_enterKey));
    expect(entered, [after]);
  });

  testWidgets('login is offered without using up the visit', (tester) async {
    final vm = _vm();
    var logins = 0;
    final entered = <String>[];
    await _pump(tester, vm, onLogin: () => logins++, onEnter: entered.add);

    await tester.tap(find.byKey(_loginKey));
    await tester.pump();

    expect(logins, 1);
    expect(vm.hasEntered, isFalse);

    // 로그인을 마치지 못해도 게스트로 입장할 수 있어야 한다.
    await tester.tap(find.byKey(_enterKey));
    expect(entered, hasLength(1));
  });

  testWidgets('follows changes made to the view model', (tester) async {
    final vm = _vm();
    await _pump(tester, vm);

    vm.reroll();
    await tester.pump();

    expect(_shownNickname(tester), vm.nickname);
  });

  testWidgets('labels the reroll button for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, _vm());

    // 아이콘 버튼의 안내 문구는 tooltip으로 낭독기에 전달된다.
    final node = tester.getSemantics(find.byKey(_rerollKey));
    expect(node.tooltip, '닉네임 다시 정하기');
    expect(node.getSemanticsData().flagsCollection.isButton, isTrue);
    semantics.dispose();
  });

  testWidgets('keeps every control at least 48 logical pixels', (tester) async {
    await _pump(tester, _vm());

    for (final key in [_enterKey, _loginKey, _rerollKey]) {
      final size = tester.getSize(find.byKey(key));
      expect(size.height, greaterThanOrEqualTo(48), reason: '$key height');
      expect(size.width, greaterThanOrEqualTo(48), reason: '$key width');
    }
  });

  for (final size in const [
    Size(320, 480),
    Size(390, 844),
    Size(430, 932),
    Size(844, 390),
    Size(1024, 768),
  ]) {
    testWidgets('builds without overflow at $size', (tester) async {
      await _pump(tester, _vm(), size: size);

      expect(tester.takeException(), isNull);
      expect(find.byKey(_enterKey), findsOneWidget);
    });
  }

  testWidgets('scrolls to every control with large text', (tester) async {
    const height = 360.0;
    await _pump(tester, _vm(), size: const Size(320, height), textScale: 2);

    expect(tester.takeException(), isNull);
    // 처음에는 로그인 버튼이 화면 밖에 있어야 스크롤이 실제로 필요한지 가려진다.
    expect(tester.getRect(find.byKey(_loginKey)).top, greaterThan(height));

    // scrollUntilVisible은 끝에 프로그램으로 스크롤해서 사용자의 드래그를 막아도 통과한다.
    // 실제 손가락 드래그로 스크롤해야 사용자가 닿을 수 있는지 검증된다.
    await tester.drag(find.byType(Scrollable), const Offset(0, -400));
    await tester.pumpAndSettle();

    final rect = tester.getRect(find.byKey(_loginKey));
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(height));
  });
}
