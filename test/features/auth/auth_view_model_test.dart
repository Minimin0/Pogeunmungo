import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/auth/domain/auth_snapshot.dart';
import 'package:pogeunmungo/features/auth/presentation/auth_view_model.dart';

import '../../support/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;
  late AuthViewModel model;

  setUp(() {
    repository = FakeAuthRepository();
    model = AuthViewModel(repository);
  });

  tearDown(() async {
    model.dispose();
    await repository.dispose();
  });

  test('authenticated snapshot rejects invalid identity and local expiry', () {
    expect(
      () => AuthSnapshot.authenticated(
        userId: 'not-a-uuid',
        expiresAt: DateTime.utc(2030),
      ),
      throwsArgumentError,
    );
    expect(
      () => AuthSnapshot.authenticated(
        userId: '00000000-0000-0000-0000-000000000001',
        expiresAt: DateTime(2030),
      ),
      throwsArgumentError,
    );
  });

  test('validates input without contacting Auth', () async {
    expect(
      await model.submit(email: 'bad', password: 'x', signUp: false),
      isFalse,
    );
    expect(repository.signInCalls, 0);
    expect(model.errorMessage, isNotNull);
  });

  test(
    'sign-up confirmation remains guest; login and switch clear identity',
    () async {
      repository.confirmEmail = true;
      expect(
        await model.submit(
          email: 'a@example.invalid',
          password: 'synthetic',
          signUp: true,
        ),
        isTrue,
      );
      expect(model.snapshot.status, AuthStatus.guest);
      expect(model.noticeMessage, isNotNull);

      repository.confirmEmail = false;
      expect(
        await model.submit(
          email: 'a@example.invalid',
          password: 'synthetic',
          signUp: false,
        ),
        isTrue,
      );
      final firstId = model.snapshot.userId;
      expect(firstId, isNotNull);
      expect(await model.signOut(), isTrue);
      expect(model.snapshot, const AuthSnapshot.guest());

      await repository.signUp('b@example.invalid', 'synthetic');
      await Future<void>.delayed(Duration.zero);
      expect(model.snapshot.userId, isNot(firstId));
      repository.emit(const AuthSnapshot.expired());
      await Future<void>.delayed(Duration.zero);
      expect(model.snapshot.status, AuthStatus.expired);
    },
  );

  test('auth failures never expose backend exception text', () async {
    repository.failNext = true;
    expect(
      await model.submit(
        email: 'a@example.invalid',
        password: 'synthetic',
        signUp: false,
      ),
      isFalse,
    );
    expect(model.errorMessage, isNot(contains('Synthetic auth failure')));
    expect(model.snapshot.status, AuthStatus.guest);
  });

  test('late restore does not replace a newer account', () async {
    final delayed = DelayedRestoreRepository();
    final restoring = AuthViewModel(delayed);
    final pending = restoring.restore();
    final newer = AuthSnapshot.authenticated(
      userId: '00000000-0000-0000-0000-000000000002',
      expiresAt: DateTime.utc(2030),
    );
    delayed.emit(newer);
    delayed.completeRestore(const AuthSnapshot.guest());
    expect(await pending, isTrue);
    expect(restoring.snapshot, newer);
    restoring.dispose();
    await delayed.dispose();
  });

  test('failed restore can recover through a fresh sign-in', () async {
    final failing = FailingRestoreRepository();
    failing.accounts['synthetic@example.invalid'] =
        '00000000-0000-0000-0000-000000000001';
    final recovering = AuthViewModel(failing);
    expect(await recovering.restore(), isFalse);
    expect(recovering.errorMessage, isNot(contains('synthetic failure')));
    expect(
      await recovering.submit(
        email: 'synthetic@example.invalid',
        password: 'synthetic',
        signUp: false,
      ),
      isTrue,
    );
    expect(recovering.snapshot.status, AuthStatus.authenticated);
    recovering.dispose();
    await failing.dispose();
  });
}

class FailingRestoreRepository extends FakeAuthRepository {
  @override
  Future<AuthSnapshot> restore() async => throw StateError('synthetic failure');
}

class DelayedRestoreRepository extends FakeAuthRepository {
  final _restore = Completer<AuthSnapshot>();

  @override
  Future<AuthSnapshot> restore() => _restore.future;

  void completeRestore(AuthSnapshot snapshot) => _restore.complete(snapshot);
}
