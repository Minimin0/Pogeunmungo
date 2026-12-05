import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/data/keychain_session_storage.dart';
import '../features/auth/data/supabase_auth_repository.dart';
import 'pogeunmungo_app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('POGEUNMUNGO_SUPABASE_URL');
  const key = String.fromEnvironment('POGEUNMUNGO_SUPABASE_KEY');
  final uri = Uri.tryParse(url);
  if (Platform.isIOS &&
      uri != null &&
      (uri.scheme == 'https' ||
          (uri.scheme == 'http' &&
              (uri.host == '127.0.0.1' || uri.host == 'localhost'))) &&
      key.startsWith('sb_publishable_')) {
    final storage = KeychainSessionStorage(url);
    try {
      await Supabase.initialize(
        url: url,
        publishableKey: key,
        debug: false,
        authOptions: FlutterAuthClientOptions(
          localStorage: storage,
          pkceAsyncStorage: KeychainPkceStorage(url),
        ),
      );
      final auth = SupabaseAuthRepository(Supabase.instance.client);
      await auth.restore();
      runApp(PogeunmungoApp(authRepository: auth));
      return;
    } catch (_) {
      // A failed restore must not keep a potentially unusable session on disk.
      try {
        await storage.removePersistedSession();
      } catch (_) {}
    }
  }
  runApp(const PogeunmungoApp());
}
