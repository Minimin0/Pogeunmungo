import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/catalog/validators.dart';
import '../../../shared/result/domain_failure.dart';
import '../../../shared/result/result.dart';
import '../../audio/domain/audio_controller.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/domain/auth_snapshot.dart';
import '../../librarian/data/memory_conversation_records.dart';
import '../../librarian/domain/conversation_message.dart';

String newConversationRequestId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class UserPreferences {
  const UserPreferences({
    required this.musicVolume,
    required this.natureVolume,
    required this.sfxVolume,
    required this.voiceSfxEnabled,
    required this.saveConversations,
  });

  final double musicVolume;
  final double natureVolume;
  final double sfxVolume;
  final bool voiceSfxEnabled;
  final bool saveConversations;

  factory UserPreferences.fromJson(Map<String, dynamic> row) => UserPreferences(
    musicVolume: (row['music_volume'] as num).toDouble(),
    natureVolume: (row['nature_volume'] as num).toDouble(),
    sfxVolume: (row['sfx_volume'] as num).toDouble(),
    voiceSfxEnabled: row['voice_sfx_enabled'] as bool,
    saveConversations: row['save_conversations'] as bool,
  );
}

abstract interface class PrivateDataRepository {
  bool get consentConfirmed;
  Future<Result<UserPreferences>> loadPreferences();
  Future<Result<UserPreferences>> updateVolume(
    AudioChannel channel,
    double value,
  );
  Future<Result<UserPreferences>> updateVoice(bool enabled);
  Future<Result<UserPreferences>> setConsent(bool allowed);
  Future<Result<SavedConversation>> saveConversation({
    required String requestId,
    required List<ConversationMessage> messages,
  });
  Future<Result<List<SavedConversation>>> listConversations();
  Future<Result<SavedConversation>> getConversation(String id);
  Future<Result<void>> deleteConversation(String? id);
  void dispose();
}

/// Local-stack-only product Data API adapter. RLS remains authoritative.
class SupabasePrivateDataRepository implements PrivateDataRepository {
  SupabasePrivateDataRepository(this._client, this._auth)
    : _userId = _auth.current.userId {
    _subscription = _auth.changes.listen((snapshot) {
      if (snapshot.userId == _userId &&
          snapshot.status == AuthStatus.authenticated) {
        return;
      }
      _userId = snapshot.userId;
      _generation++;
      _consent = false;
      _preferences = null;
    });
  }

  final SupabaseClient _client;
  final AuthRepository _auth;
  late final StreamSubscription<AuthSnapshot> _subscription;
  String? _userId;
  int _generation = 0;
  bool _consent = false;
  UserPreferences? _preferences;

  UserPreferences? get cachedPreferences => _preferences;
  @override
  bool get consentConfirmed => _consent;

  String? _currentUser() {
    final snapshot = _auth.current;
    final session = _client.auth.currentSession;
    if (snapshot.status != AuthStatus.authenticated ||
        snapshot.userId == null ||
        snapshot.expiresAt!.isBefore(DateTime.now().toUtc()) ||
        session == null ||
        session.user.id != snapshot.userId ||
        session.expiresAt == null ||
        session.expiresAt! * 1000 <= DateTime.now().millisecondsSinceEpoch) {
      return null;
    }
    return snapshot.userId;
  }

  bool _sameUser(String user, int generation) =>
      generation == _generation && _currentUser() == user;

  @override
  Future<Result<UserPreferences>> loadPreferences() async {
    final user = _currentUser();
    if (user == null) return _fail(DomainErrorCode.unauthenticated);
    final generation = _generation;
    try {
      var row = await _client
          .from('user_preferences')
          .select()
          .eq('user_id', user)
          .maybeSingle();
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      if (row == null) {
        try {
          await _client.from('user_preferences').insert({'user_id': user});
        } on PostgrestException catch (error) {
          if (error.code != '23505') rethrow;
        }
        if (!_sameUser(user, generation)) {
          return _fail(DomainErrorCode.forbidden);
        }
        row = await _client
            .from('user_preferences')
            .select()
            .eq('user_id', user)
            .single();
      }
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      final preferences = UserPreferences.fromJson(row);
      _preferences = preferences;
      _consent = preferences.saveConversations;
      return Success(preferences);
    } catch (error) {
      return _error(error);
    }
  }

  @override
  Future<Result<UserPreferences>> updateVolume(
    AudioChannel channel,
    double value,
  ) async {
    if (!value.isFinite || value < 0 || value > 1) {
      return _fail(DomainErrorCode.invalidInput);
    }
    final column = switch (channel) {
      AudioChannel.music => 'music_volume',
      AudioChannel.nature => 'nature_volume',
      AudioChannel.effects || AudioChannel.voice => 'sfx_volume',
    };
    return _update({column: value});
  }

  @override
  Future<Result<UserPreferences>> updateVoice(bool enabled) =>
      _update({'voice_sfx_enabled': enabled});

  @override
  Future<Result<UserPreferences>> setConsent(bool allowed) async {
    // A revoke blocks new plaintext requests immediately, before the HTTP call.
    if (!allowed) _consent = false;
    return _update({'save_conversations': allowed});
  }

  Future<Result<UserPreferences>> _update(Map<String, Object> values) async {
    final user = _currentUser();
    if (user == null) return _fail(DomainErrorCode.unauthenticated);
    final generation = _generation;
    try {
      final rows = await _client
          .from('user_preferences')
          .update(values)
          .eq('user_id', user)
          .select();
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      if (rows.length != 1) return _fail(DomainErrorCode.forbidden);
      final preferences = UserPreferences.fromJson(rows.single);
      _preferences = preferences;
      _consent = preferences.saveConversations;
      return Success(preferences);
    } catch (error) {
      return _error(error);
    }
  }

  @override
  Future<Result<SavedConversation>> saveConversation({
    required String requestId,
    required List<ConversationMessage> messages,
  }) async {
    final user = _currentUser();
    if (user == null) return _fail(DomainErrorCode.unauthenticated);
    if (!_consent) return _fail(DomainErrorCode.consentRequired);
    if (!isCanonicalUuid(requestId) ||
        messages.isEmpty ||
        messages.length > 50 ||
        messages.any(
          (message) =>
              !{'user', 'librarian'}.contains(message.role) ||
              message.content.trim().isEmpty ||
              message.content.length > 2000,
        )) {
      return _fail(DomainErrorCode.invalidInput);
    }
    final generation = _generation;
    try {
      // Confirm consent on the server before transmitting any plaintext.
      final row = await _client
          .from('user_preferences')
          .select('save_conversations')
          .eq('user_id', user)
          .maybeSingle();
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      if (!_consent || row?['save_conversations'] != true) {
        _consent = false;
        return _fail(DomainErrorCode.consentRequired);
      }
      await _client.rpc(
        'save_conversation',
        params: {
          'p_request_id': requestId,
          'p_messages': [
            for (final message in messages)
              {'role': message.role, 'content': message.content},
          ],
        },
      );
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      return await getConversation(requestId);
    } catch (error) {
      return _error(error);
    }
  }

  @override
  Future<Result<List<SavedConversation>>> listConversations() async {
    final user = _currentUser();
    if (user == null) return _fail(DomainErrorCode.unauthenticated);
    final generation = _generation;
    try {
      final rows = await _client
          .from('conversations')
          .select('id,saved_at')
          .eq('user_id', user)
          .order('saved_at', ascending: false);
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      return Success([
        for (final row in rows)
          SavedConversation(
            id: row['id'] as String,
            savedAt: DateTime.parse(row['saved_at'] as String).toUtc(),
            messages: const [],
          ),
      ]);
    } catch (error) {
      return _error(error);
    }
  }

  @override
  Future<Result<SavedConversation>> getConversation(String id) async {
    if (!isCanonicalUuid(id)) return _fail(DomainErrorCode.invalidInput);
    final user = _currentUser();
    if (user == null) return _fail(DomainErrorCode.unauthenticated);
    final generation = _generation;
    try {
      final row = await _client
          .from('conversations')
          .select('id,saved_at')
          .eq('id', id)
          .eq('user_id', user)
          .maybeSingle();
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      if (row == null) return _fail(DomainErrorCode.forbidden);
      final messages = await _client
          .from('conversation_messages')
          .select('content')
          .eq('conversation_id', id)
          .eq('user_id', user)
          .order('sequence_no', ascending: true);
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      return Success(
        SavedConversation(
          id: id,
          savedAt: DateTime.parse(row['saved_at'] as String).toUtc(),
          messages: List.unmodifiable([
            for (final message in messages) message['content'] as String,
          ]),
        ),
      );
    } catch (error) {
      return _error(error);
    }
  }

  @override
  Future<Result<void>> deleteConversation(String? id) async {
    if (id != null && !isCanonicalUuid(id)) {
      return _fail(DomainErrorCode.invalidInput);
    }
    final user = _currentUser();
    if (user == null) return _fail(DomainErrorCode.unauthenticated);
    final generation = _generation;
    try {
      var query = _client.from('conversations').delete().eq('user_id', user);
      if (id != null) query = query.eq('id', id);
      await query;
      if (!_sameUser(user, generation)) return _fail(DomainErrorCode.forbidden);
      return const Success(null);
    } catch (error) {
      return _error(error);
    }
  }

  @override
  void dispose() {
    _generation++;
    _consent = false;
    _preferences = null;
    _subscription.cancel();
  }

  Failure<T> _fail<T>(DomainErrorCode code) => Failure(DomainFailure.of(code));

  Failure<T> _error<T>(Object error) {
    if (error is SocketException || error is TimeoutException) {
      return _fail(DomainErrorCode.networkUnavailable);
    }
    if (error is PostgrestException) {
      return _fail(switch (error.code) {
        '42501' || 'PGRST301' => DomainErrorCode.forbidden,
        '23505' => DomainErrorCode.conflict,
        '22023' => DomainErrorCode.invalidInput,
        _ => DomainErrorCode.storageFailure,
      });
    }
    if (error is FormatException || error is TypeError) {
      return _fail(DomainErrorCode.storageFailure);
    }
    return _fail(DomainErrorCode.networkUnavailable);
  }
}
