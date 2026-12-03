import 'dart:async';

import 'package:flutter/material.dart';

import '../../../shared/app_button.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_snapshot.dart';
import 'auth_view_model.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({
    required this.repository,
    this.onContinueAsGuest,
    this.onAuthenticated,
    this.startupNotice,
    super.key,
  });

  final AuthRepository repository;
  final VoidCallback? onContinueAsGuest;
  final VoidCallback? onAuthenticated;
  final String? startupNotice;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  late final AuthViewModel model;
  final email = TextEditingController();
  final password = TextEditingController();
  bool signUp = false;

  @override
  void initState() {
    super.initState();
    model = AuthViewModel(widget.repository);
    unawaited(model.restore());
  }

  @override
  void dispose() {
    password.clear();
    password.dispose();
    email.dispose();
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('선택적 로그인')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: model,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text('로그인하지 않아도 서점을 이용할 수 있어요.'),
            if (widget.startupNotice case final notice?)
              Semantics(liveRegion: true, child: Text(notice)),
            const SizedBox(height: 24),
            if (model.snapshot.status == AuthStatus.authenticated) ...[
              const Text('로그인되어 있어요.'),
              const SizedBox(height: 16),
              AppButton(
                label: '로그아웃',
                onPressed: model.busy ? null : () => unawaited(model.signOut()),
              ),
              TextButton(
                onPressed: model.busy ? null : () => unawaited(model.signOut()),
                child: const Text('다른 계정 사용'),
              ),
            ] else ...[
              if (model.snapshot.status == AuthStatus.expired)
                const Text('세션이 만료됐어요. 다시 로그인해 주세요.'),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: '이메일'),
              ),
              TextField(
                controller: password,
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: [
                  signUp ? AutofillHints.newPassword : AutofillHints.password,
                ],
                decoration: const InputDecoration(labelText: '비밀번호'),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              AppButton(
                label: signUp ? '회원가입' : '로그인',
                onPressed: model.busy ? null : _submit,
              ),
              TextButton(
                onPressed: model.busy
                    ? null
                    : () => setState(() => signUp = !signUp),
                child: Text(signUp ? '로그인으로 돌아가기' : '회원가입하기'),
              ),
              TextButton(
                onPressed: model.busy
                    ? null
                    : widget.onContinueAsGuest ??
                          () => Navigator.of(context).maybePop(),
                child: const Text('로그인 없이 계속하기'),
              ),
            ],
            if (model.busy) const LinearProgressIndicator(),
            if (model.errorMessage case final message?)
              Semantics(liveRegion: true, child: Text(message)),
            if (model.noticeMessage case final message?)
              Semantics(liveRegion: true, child: Text(message)),
          ],
        ),
      ),
    ),
  );

  void _submit() {
    unawaited(
      model
          .submit(email: email.text, password: password.text, signUp: signUp)
          .then((success) {
            if (mounted && success) {
              password.clear();
              if (model.snapshot.status == AuthStatus.authenticated) {
                widget.onAuthenticated?.call();
              }
            }
          }),
    );
  }
}
