import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/auth/presentation/auth_page.dart';

import '../../support/fake_auth_repository.dart';

void main() {
  testWidgets('guest can continue and form supports sign-up and logout', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    var continuedAsGuest = false;
    await tester.pumpWidget(
      MaterialApp(
        home: AuthPage(
          repository: repository,
          onContinueAsGuest: () => continuedAsGuest = true,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('로그인 없이 계속하기'));
    expect(continuedAsGuest, isTrue);
    await tester.tap(find.text('회원가입하기'));
    await tester.enterText(find.byType(TextField).at(0), 'a@example.invalid');
    await tester.enterText(find.byType(TextField).at(1), 'synthetic');
    await tester.tap(find.text('회원가입'));
    await tester.pumpAndSettle();
    expect(find.text('로그인되어 있어요.'), findsOneWidget);
    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    expect(find.text('로그인 없이 계속하기'), findsOneWidget);
    await repository.dispose();
  });
}
