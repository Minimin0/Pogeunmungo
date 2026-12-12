import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _url = String.fromEnvironment('POC_SUPABASE_URL');
const _key = String.fromEnvironment('POC_SUPABASE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_url != 'http://127.0.0.1:55321' || _key.isEmpty) {
    throw StateError('Local POC configuration is missing');
  }
  await Supabase.initialize(url: _url, publishableKey: _key);
  runApp(const MaterialApp(home: _BackendPocPage()));
}

class _BackendPocPage extends StatefulWidget {
  const _BackendPocPage();

  @override
  State<_BackendPocPage> createState() => _BackendPocPageState();
}

class _BackendPocPageState extends State<_BackendPocPage> {
  String result = 'Checking local Auth and RLS…';

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final client = Supabase.instance.client;
    try {
      await client.auth.signOut();
      if (client.auth.currentUser != null) {
        throw StateError('Guest state failed');
      }
      final random = Random.secure();
      final nonce = List.generate(
        12,
        (_) => random.nextInt(16).toRadixString(16),
      ).join();
      final email = 'poc-flutter-$nonce@example.invalid';
      final password = List.generate(
        32,
        (_) => random.nextInt(16).toRadixString(16),
      ).join();
      final response = await client.auth.signUp(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null || response.session == null) {
        throw StateError('Local sign-up failed');
      }
      await client.from('poc_consent').insert({
        'user_id': user.id,
        'save_conversations': true,
      });
      final rows = await client.from('poc_consent').select('user_id');
      if (rows.length != 1 || rows.single['user_id'] != user.id) {
        throw StateError('Own-row access failed');
      }
      await client.auth.signOut();
      if (client.auth.currentUser != null) {
        throw StateError('Logout failed');
      }
      if (mounted) {
        setState(() => result = 'PASS: guest → sign-up → own row → logout');
      }
    } catch (error) {
      if (mounted) {
        setState(() => result = 'FAIL: ${error.runtimeType}');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Backend POC')),
    body: SafeArea(
      child: Center(child: Text(result, textAlign: TextAlign.center)),
    ),
  );
}
