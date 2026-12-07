import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const sessionStorageChannel = MethodChannel('pogeunmungo/auth_keychain');

/// iOS-only Supabase session storage. Native errors contain codes, never tokens.
class KeychainSessionStorage extends LocalStorage {
  KeychainSessionStorage(this.url, {MethodChannel? channel})
    : _channel = channel ?? sessionStorageChannel;

  final String url;
  final MethodChannel _channel;

  String get _account => 'session:${Uri.parse(url).authority}';
  String get _legacyKey =>
      'sb-${Uri.parse(url).host.split('.').first}-auth-token';

  @override
  Future<void> initialize() async {
    // Discard any old plaintext session; require a fresh login instead of
    // silently migrating an unverified session into Keychain.
    await _channel.invokeMethod<void>('clearLegacy', {
      'keys': [_legacyKey, 'supabase.auth.token-code-verifier'],
    });
  }

  @override
  Future<bool> hasAccessToken() async => (await accessToken()) != null;

  @override
  Future<String?> accessToken() =>
      _channel.invokeMethod<String>('read', {'account': _account});

  @override
  Future<void> persistSession(String persistSessionString) =>
      _channel.invokeMethod<void>('write', {
        'account': _account,
        'value': persistSessionString,
      });

  @override
  Future<void> removePersistedSession() =>
      _channel.invokeMethod<void>('delete', {'account': _account});
}

class KeychainPkceStorage extends GotrueAsyncStorage {
  KeychainPkceStorage(this.url, {MethodChannel? channel})
    : _channel = channel ?? sessionStorageChannel;

  final String url;
  final MethodChannel _channel;

  String _account(String key) => 'pkce:${Uri.parse(url).authority}:$key';

  @override
  Future<String?> getItem({required String key}) =>
      _channel.invokeMethod<String>('read', {'account': _account(key)});

  @override
  Future<void> setItem({required String key, required String value}) => _channel
      .invokeMethod<void>('write', {'account': _account(key), 'value': value});

  @override
  Future<void> removeItem({required String key}) =>
      _channel.invokeMethod<void>('delete', {'account': _account(key)});
}
