import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/app_router.dart';
import 'package:pogeunmungo/app/app_services.dart';
import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/app/routes.dart';
import 'package:pogeunmungo/features/catalog/data/catalog_envelope.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';

import '../support/catalog_json.dart';

void main() {
  test('catalog reason crosses the typed book-card route without mutation', () {
    final catalog = CatalogEnvelope.parse({
      'catalogVersion': '2026.11.30-test',
      'books': [validBookJson()],
    });
    final book = catalog.byId('11111111-1111-4111-8111-111111111111')!;
    final reason = book.reasonFor(theme: EmotionTheme.tiredDay);
    final args = BookCardArgs.forRecommendation(
      book: book,
      currentCatalogVersion: catalog.catalogVersion,
      theme: EmotionTheme.tiredDay,
    ).valueOrNull!;
    final services = AppServices.local();
    addTearDown(services.dispose);
    final route = generateAppRoute(
      RouteSettings(name: AppRoutes.bookCard, arguments: args),
      services,
    );

    expect(route, isNotNull);
    expect(route!.settings.arguments, same(args));
    expect(args.reasonText, reason.text);
    expect(args.reasonIsPersonalized, isTrue);
    expect(Book.fromJson(book.toJson()).toJson(), book.toJson());
    expect(catalog.byId(book.id), same(book));
  });

  test('fallback reason remains generic through the book-card argument', () {
    final book = Book.fromJson(validBookJson());
    final reason = book.reasonFor(theme: EmotionTheme.freshStart);
    final args = BookCardArgs.forRecommendation(
      book: book,
      currentCatalogVersion: book.catalogVersion,
      theme: EmotionTheme.freshStart,
    ).valueOrNull!;

    expect(reason.source, ReasonSource.fallback);
    expect(args.reasonText, reason.text);
    expect(args.reasonIsPersonalized, isFalse);
  });
}
