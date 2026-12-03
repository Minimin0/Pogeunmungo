import 'package:flutter/services.dart';

import '../features/bookshelf/data/memory_bookshelf_repository.dart';
import '../features/bookshelf/domain/bookshelf_repository.dart';
import '../features/catalog/data/local_catalog_repository.dart';
import '../features/catalog/domain/catalog_repository.dart';

/// 화면들이 함께 쓰는 저장소 묶음. 앱이 하나를 만들어 소유하고 라우트가 읽는다.
///
/// 카탈로그와 책장은 앱 전체에서 한 인스턴스를 공유해야 카드에서 보관한 책이
/// 책장에 보인다.
class AppServices {
  AppServices({required this.catalog, required this.shelf});

  /// 번들된 초안 카탈로그와 세션 메모리 책장(게스트)으로 구성한다.
  ///
  /// 초안 도서는 검수 전이라 추천·탐색 목록에 나오지 않는다. 서버(Supabase)와
  /// 연동한 로그인 책장은 제품 DB 계약이 승인된 뒤 별도 구현으로 바꾼다.
  factory AppServices.local() {
    final catalog = LocalCatalogRepository(
      loader: () => rootBundle.loadString(catalogAsset),
    );
    return AppServices(
      catalog: catalog,
      shelf: MemoryBookshelfRepository(
        catalog: catalog,
        userChanges: const Stream<String?>.empty(),
      ),
    );
  }

  static const catalogAsset = 'assets/data/books.draft.json';

  final CatalogRepository catalog;
  final BookshelfRepository shelf;

  void dispose() => shelf.dispose();
}
