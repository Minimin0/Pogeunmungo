import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/auth_repository.dart';
import '../domain/auth_snapshot.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this.repository) : snapshot = repository.current {
    _subscription = repository.changes.listen((next) {
      snapshot = next;
      if (next.status == AuthStatus.authenticated) {
        errorMessage = null;
        noticeMessage = null;
      }
      notifyListeners();
    });
  }

  final AuthRepository repository;
  late final StreamSubscription<AuthSnapshot> _subscription;
  AuthSnapshot snapshot;
  bool busy = false;
  String? errorMessage;
  String? noticeMessage;
  bool _disposed = false;

  Future<bool> restore() async {
    if (busy) return false;
    busy = true;
    notifyListeners();
    try {
      await repository.restore();
      snapshot = repository.current;
      errorMessage = null;
      return true;
    } catch (_) {
      snapshot = repository.current;
      errorMessage = '세션을 확인하지 못했어요. 다시 시도해 주세요.';
      return false;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> submit({
    required String email,
    required String password,
    required bool signUp,
  }) async {
    if (busy) return false;
    email = email.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
        password.isEmpty) {
      errorMessage = '이메일과 비밀번호를 확인해 주세요.';
      notifyListeners();
      return false;
    }
    busy = true;
    errorMessage = null;
    noticeMessage = null;
    notifyListeners();
    try {
      if (signUp) {
        await repository.signUp(email, password);
      } else {
        await repository.signIn(email, password);
      }
      snapshot = repository.current;
      if (signUp && snapshot.status == AuthStatus.guest) {
        noticeMessage = '가입 확인 메일을 확인해 주세요.';
      }
      return true;
    } catch (_) {
      snapshot = repository.current;
      errorMessage = '인증하지 못했어요. 입력과 연결 상태를 확인하고 다시 시도해 주세요.';
      return false;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> signOut() async {
    if (busy) return false;
    busy = true;
    errorMessage = null;
    noticeMessage = null;
    notifyListeners();
    try {
      await repository.signOut();
      snapshot = repository.current;
      return true;
    } catch (_) {
      snapshot = repository.current;
      errorMessage = snapshot.status == AuthStatus.guest
          ? '기기에서 로그아웃했어요. 서버 연결을 확인해 주세요.'
          : '로그아웃하지 못했어요. 다시 시도해 주세요.';
      return false;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
