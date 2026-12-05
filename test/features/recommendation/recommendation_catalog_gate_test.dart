import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/catalog/domain/catalog_repository.dart';
import 'package:pogeunmungo/features/recommendation/presentation/recommendation_catalog_gate.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

import '../../support/catalog_json.dart';

const _version = '2026.11.30-test';

class _FakeCatalog implements CatalogRepository {
  _FakeCatalog({this.books = const [], this.failure});

  List<Book> books;
  DomainFailure? failure;
  int loads = 0;

  @override
  Future<Result<String>> catalogVersion() async =>
      failure == null ? const Success(_version) : Failure(failure!);

  @override
  Future<Result<List<Book>>> list() async {
    loads++;
    return failure == null ? Success(books) : Failure(failure!);
  }

  @override
  Future<Result<Book>> getById(String id) => throw UnimplementedError();
}

Future<void> _pump(
  WidgetTester tester,
  _FakeCatalog catalog, {
  VoidCallback? onReturnToShop,
  void Function(List<Book>, String)? onBuilt,
}) => tester.pumpWidget(
  MaterialApp(
    home: RecommendationCatalogGate(
      catalog: catalog,
      onReturnToShop: onReturnToShop ?? () {},
      builder: (context, books, version) {
        onBuilt?.call(books, version);
        return Text('추천 화면 ${books.length}권 $version');
      },
    ),
  ),
);

void main() {
  testWidgets('읽는 동안 진행 표시를 보인다', (tester) async {
    await _pump(tester, _FakeCatalog());
    expect(
      find.byKey(const Key('recommendation_catalog_loading')),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('공개 도서가 있으면 도서 목록과 카탈로그 버전으로 추천 화면을 만든다', (tester) async {
    final books = [Book.fromJson(validBookJson())];
    await _pump(tester, _FakeCatalog(books: books));
    await tester.pumpAndSettle();
    expect(find.text('추천 화면 1권 $_version'), findsOneWidget);
    expect(find.byKey(const Key('recommendation_catalog_empty')), findsNothing);
  });

  testWidgets('공개 도서가 없으면 합성 도서로 대체하지 않고 빈 상태를 안내한다', (tester) async {
    var built = false;
    await _pump(tester, _FakeCatalog(), onBuilt: (_, _) => built = true);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('recommendation_catalog_empty')),
      findsOneWidget,
    );
    expect(find.text('아직 추천할 책이 준비되지 않았어요'), findsOneWidget);
    expect(built, isFalse);
  });

  testWidgets('빈 상태에서 서점으로 돌아갈 수 있다', (tester) async {
    var returned = 0;
    await _pump(tester, _FakeCatalog(), onReturnToShop: () => returned++);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('recommendation_catalog_back')));
    expect(returned, 1);
  });

  testWidgets('읽기에 실패하면 안내와 다시 시도를 보이고 누르면 다시 읽는다', (tester) async {
    final catalog = _FakeCatalog(
      failure: DomainFailure.of(DomainErrorCode.storageFailure),
    );
    await _pump(tester, catalog);
    await tester.pumpAndSettle();
    expect(find.text('책 목록을 불러오지 못했어요'), findsOneWidget);

    catalog
      ..failure = null
      ..books = [Book.fromJson(validBookJson())];
    await tester.tap(find.byKey(const Key('recommendation_catalog_retry')));
    await tester.pumpAndSettle();
    expect(find.text('추천 화면 1권 $_version'), findsOneWidget);
  });

  testWidgets('다시 시도할 수 없는 실패에는 버튼이 없다', (tester) async {
    await _pump(
      tester,
      _FakeCatalog(failure: DomainFailure.of(DomainErrorCode.unknown)),
    );
    await tester.pumpAndSettle();
    expect(find.text('책 목록을 불러오지 못했어요'), findsOneWidget);
    expect(find.byKey(const Key('recommendation_catalog_retry')), findsNothing);
  });
}
