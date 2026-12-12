import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/app_services.dart';
import 'package:pogeunmungo/app/pogeunmungo_app.dart';
import 'package:pogeunmungo/features/auth/domain/auth_snapshot.dart';

import '../support/fake_auth_repository.dart';

void main() {
  testWidgets('storage failure leaves guest journey but blocks unsafe login', (
    tester,
  ) async {
    await tester.pumpWidget(
      const PogeunmungoApp(authNotice: '기기의 보안 저장소를 사용할 수 없어 로그인을 시작할 수 없어요.'),
    );
    await tester.tap(find.byKey(const Key('entrance_login')));
    await tester.pumpAndSettle();
    expect(find.textContaining('보안 저장소를 사용할 수 없어'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('recoverable auth failure keeps login available', (tester) async {
    final auth = FakeAuthRepository();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      PogeunmungoApp(
        authRepository: auth,
        authNotice: '이전 세션을 확인하지 못했어요. 다시 로그인해 주세요.',
      ),
    );
    await tester.tap(find.byKey(const Key('entrance_login')));
    await tester.pumpAndSettle();
    expect(find.textContaining('다시 로그인해 주세요'), findsOneWidget);
    expect(find.text('로그인', skipOffstage: false), findsWidgets);
  });

  testWidgets('entrance login returns to the guest journey after sign-in', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    auth.accounts['synthetic@example.invalid'] =
        '00000000-0000-0000-0000-000000000001';
    addTearDown(auth.dispose);
    await tester.pumpWidget(PogeunmungoApp(authRepository: auth));
    await tester.tap(find.byKey(const Key('entrance_login')));
    await tester.pumpAndSettle();
    expect(find.text('선택적 로그인'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField).at(0),
      'synthetic@example.invalid',
    );
    await tester.enterText(find.byType(TextField).at(1), 'synthetic');
    await tester.tap(find.text('로그인').last);
    await tester.pumpAndSettle();
    expect(find.text('서점에 들어가기'), findsOneWidget);
    expect(find.text('선택적 로그인'), findsNothing);
    expect(auth.current.userId, '00000000-0000-0000-0000-000000000001');
  });

  test('account switch resets session consent and records', () async {
    final auth = FakeAuthRepository();
    final services = AppServices.local(auth: auth);
    addTearDown(() async {
      services.dispose();
      await auth.dispose();
    });
    final first = AuthSnapshot.authenticated(
      userId: '00000000-0000-0000-0000-000000000001',
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
    final second = AuthSnapshot.authenticated(
      userId: '00000000-0000-0000-0000-000000000002',
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
    auth.emit(first);
    await Future<void>.delayed(Duration.zero);
    expect(services.conversations.setConsent(true).isSuccess, isTrue);
    final saved = await services.conversations.save(
      id: '00000000-0000-4000-8000-000000000001',
      messages: ['합성 테스트 대화'],
    );
    expect(saved.isSuccess, isTrue);
    auth.emit(second);
    await Future<void>.delayed(Duration.zero);
    expect(services.conversations.saveConversations, isFalse);
    expect((await services.conversations.list()).valueOrNull, isEmpty);
    auth.emit(const AuthSnapshot.guest());
    await Future<void>.delayed(Duration.zero);
    expect(services.conversations.isAuthenticated, isFalse);
  });
}
