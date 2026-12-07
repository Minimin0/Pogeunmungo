import 'dart:io';

import 'package:flutter/services.dart';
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
    SupabaseAuthRepository? auth;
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
      auth = SupabaseAuthRepository(Supabase.instance.client);
      await auth.restore();
      runApp(
        PogeunmungoApp(
          authRepository: auth,
          localClient: uri.host == '127.0.0.1' || uri.host == 'localhost'
              ? Supabase.instance.client
              : null,
        ),
      );
      return;
    } on PlatformException {
      // Keychain failure: no plaintext fallback, guest flow remains available.
      if (auth != null) {
        try {
          await auth.signOut();
        } catch (_) {}
      }
      try {
        await storage.removePersistedSession();
      } catch (_) {}
      runApp(
        const PogeunmungoApp(
          authNotice: '기기의 보안 저장소를 사용할 수 없어 로그인을 시작할 수 없어요.',
        ),
      );
      return;
    } catch (_) {
      // A failed restore must not keep a potentially unusable session on disk.
      try {
        await storage.removePersistedSession();
      } catch (_) {}
      if (auth != null) {
        try {
          await auth.signOut();
        } catch (_) {}
        runApp(
          PogeunmungoApp(
            authRepository: auth,
            authNotice: '이전 세션을 확인하지 못했어요. 다시 로그인해 주세요.',
            localClient: uri.host == '127.0.0.1' || uri.host == 'localhost'
                ? Supabase.instance.client
                : null,
          ),
        );
        return;
      }
    }
  }
  runApp(
    PogeunmungoApp(
      authNotice: uri != null && url.isNotEmpty && key.isNotEmpty
          ? '인증 서비스를 시작하지 못했어요. 앱을 다시 열어 주세요.'
          : null,
    ),
  );
}
