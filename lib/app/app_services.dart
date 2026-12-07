import 'package:flutter/services.dart';

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/audio/data/just_audio_port.dart';
import '../features/audio/data/audio_sfx_player.dart';
import '../features/audio/domain/audio_controller.dart';
import '../features/audio/domain/scene_audio.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/librarian/data/memory_conversation_records.dart';
import '../features/recommendation/data/memory_recommendation_history.dart';
import '../features/recommendation/data/supabase_recommendation_history_repository.dart';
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
    RecommendationHistory? history,
  }) {
    audio = AudioController({
      for (final channel in AudioChannel.values) channel: JustAudioPort(),
    });
    sfx = AudioSfxPlayer(audio);
    sceneAudio = SceneAudio(audio);
    this.history =
        history ?? MemoryRecommendationHistory(catalog: catalog, auth: auth);
    conversations = MemoryConversationRecords(auth: auth);
  }

  /// 번들 카탈로그와 세션 메모리 책장으로 구성한다.
  ///
  /// 추천·검색·책 카드·책장·추천 이력은 동일한 카탈로그를 사용한다.
  /// 서버 책장은 실제 Auth/RLS 검증 뒤 별도 구현으로 연결한다.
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
      history: auth != null && localClient != null
          ? SessionRecommendationHistory(
              auth: auth,
              memory: MemoryRecommendationHistory(catalog: catalog, auth: auth),
              server: SupabaseRecommendationHistoryRepository(
                client: localClient,
                auth: auth,
                catalog: catalog,
              ),
            )
          : null,
      privateData: auth != null && localClient != null
          ? SupabasePrivateDataRepository(localClient, auth)
          : null,
      shelf: MemoryBookshelfRepository(
        catalog: catalog,
        userChanges:
            auth?.changes.map((snapshot) => snapshot.userId) ??
            const Stream<String?>.empty(),
        initialUserId: auth?.current.userId,
      ),
    );
  }

  static const catalogAsset = 'assets/data/books.reviewed.json';

  final CatalogRepository catalog;
  final BookshelfRepository shelf;
  final AuthRepository? auth;
  final PrivateDataRepository? privateData;
  late final AudioController audio;
  late final SfxPlayer sfx;

  /// 장면별 BGM·자연음. 화면은 `enter`/`leave`만 부른다.
  late final SceneAudio sceneAudio;
  late final RecommendationHistory history;
  late final MemoryConversationRecords conversations;

  void dispose() {
    shelf.dispose();
    history.dispose();
    conversations.dispose();
    privateData?.dispose();
    sceneAudio.detach();
    unawaited(audio.disposeAudio().catchError((Object _) {}));
  }
}
