import 'package:flutter/services.dart';

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/audio/data/silent_audio_port.dart';
import '../features/audio/data/just_audio_port.dart';
import '../features/audio/data/audio_sfx_player.dart';
import '../features/audio/domain/audio_controller.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/librarian/data/memory_conversation_records.dart';
import '../features/recommendation/data/debug_catalog.dart';
import '../features/recommendation/data/memory_recommendation_history.dart';
import '../features/bookshelf/data/memory_bookshelf_repository.dart';
import '../features/bookshelf/domain/bookshelf_repository.dart';
import '../features/catalog/data/local_catalog_repository.dart';
import '../features/catalog/domain/catalog_repository.dart';
import '../features/settings/data/supabase_private_data_repository.dart';
import '../shared/audio/sfx_player.dart';

/// 화면들이 함께 쓰는 저장소 묶음. 앱이 하나를 만들어 소유하고 라우트가 읽는다.
///
/// 카탈로그와 책장은 앱 전체에서 한 인스턴스를 공유해야 카드에서 보관한 책이
/// 책장에 보인다.
class AppServices {
  AppServices({
    required this.catalog,
    required this.shelf,
    this.auth,
    this.privateData,
    CatalogRepository? historyCatalog,
  }) {
    audio = AudioController({
      for (final channel in AudioChannel.values)
        channel:
            channel == AudioChannel.effects || channel == AudioChannel.voice
            ? JustAudioPort()
            : const SilentAudioPort(),
    });
    sfx = AudioSfxPlayer(audio);
    history = MemoryRecommendationHistory(
      catalog: historyCatalog ?? catalog,
      auth: auth,
    );
    conversations = MemoryConversationRecords(auth: auth);
  }

  /// 번들된 초안 카탈로그와 세션 메모리 책장(게스트)으로 구성한다.
  ///
  /// 초안 도서는 검수 전이라 추천·탐색 목록에 나오지 않는다. 서버(Supabase)와
  /// 연동한 로그인 책장은 제품 DB 계약이 승인된 뒤 별도 구현으로 바꾼다.
  factory AppServices.local({
    AuthRepository? auth,
    SupabaseClient? localClient,
  }) {
    final catalog = LocalCatalogRepository(
      loader: () => rootBundle.loadString(catalogAsset),
    );
    return AppServices(
      catalog: catalog,
      auth: auth,
      privateData: auth != null && localClient != null
          ? SupabasePrivateDataRepository(localClient, auth)
          : null,
      historyCatalog: debugHistoryCatalog(),
      shelf: MemoryBookshelfRepository(
        catalog: catalog,
        userChanges:
            auth?.changes.map((snapshot) => snapshot.userId) ??
            const Stream<String?>.empty(),
        initialUserId: auth?.current.userId,
      ),
    );
  }

  static const catalogAsset = 'assets/data/books.draft.json';

  final CatalogRepository catalog;
  final BookshelfRepository shelf;
  final AuthRepository? auth;
  final PrivateDataRepository? privateData;
  late final AudioController audio;
  late final SfxPlayer sfx;
  late final MemoryRecommendationHistory history;
  late final MemoryConversationRecords conversations;

  void dispose() {
    shelf.dispose();
    history.dispose();
    conversations.dispose();
    privateData?.dispose();
    unawaited(audio.disposeAudio().catchError((Object _) {}));
  }
}
