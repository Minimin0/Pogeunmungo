import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/auth/data/keychain_session_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'session and PKCE values use native storage and clear legacy keys',
    () async {
      final values = <String, String>{};
      List<String>? removedLegacyKeys;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(sessionStorageChannel, (call) async {
            final args = call.arguments as Map<Object?, Object?>;
            switch (call.method) {
              case 'clearLegacy':
                removedLegacyKeys = (args['keys'] as List<Object?>)
                    .cast<String>();
                return null;
              case 'read':
                return values[args['account']];
              case 'write':
                values[args['account'] as String] = args['value'] as String;
                return null;
              case 'delete':
                values.remove(args['account']);
                return null;
            }
            throw PlatformException(code: 'unexpected_method');
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(sessionStorageChannel, null),
      );

      final storage = KeychainSessionStorage('http://127.0.0.1:55321');
      await storage.initialize();
      expect(removedLegacyKeys, [
        'sb-127-auth-token',
        'supabase.auth.token-code-verifier',
      ]);
      expect(await storage.hasAccessToken(), isFalse);
      await storage.persistSession('synthetic-session');
      expect(
        await KeychainSessionStorage('http://127.0.0.1:55321').accessToken(),
        'synthetic-session',
      );
      expect(
        await KeychainSessionStorage('https://example.test').hasAccessToken(),
        isFalse,
      );
      await storage.removePersistedSession();
      expect(await storage.accessToken(), isNull);

      final pkce = KeychainPkceStorage('http://127.0.0.1:55321');
      await pkce.setItem(key: 'verifier', value: 'synthetic-verifier');
      expect(await pkce.getItem(key: 'verifier'), 'synthetic-verifier');
      await pkce.removeItem(key: 'verifier');
      expect(await pkce.getItem(key: 'verifier'), isNull);
    },
  );
}
