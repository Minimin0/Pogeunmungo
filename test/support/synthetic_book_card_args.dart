import 'dart:convert';
import 'dart:io';

import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/shared/catalog/book.dart';
import 'package:pogeunmungo/shared/catalog/taxonomy.dart';

/// UI 테스트용 합성 카탈로그에서 실제 도서 이유를 거쳐 카드 인자를 만든다.
BookCardArgs syntheticBookCardArgs(
  String id, {
  String? reason,
  bool personalized = false,
  String? version,
}) {
  if (reason == null && version == null) return BookCardArgs(bookId: id);
  final catalog = jsonDecode(
    File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final raw = (catalog['books'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((book) => book['id'] == id);
  if (version != null) raw['catalogVersion'] = version;
  final reasons = Map<String, String>.from(raw['recommendationReasons'] as Map);
  if (reason != null) {
    reasons[personalized ? 'theme:tired_day' : 'default'] = reason;
  }
  raw['recommendationReasons'] = reasons;
  final book = Book.fromJson(raw);
  return BookCardArgs.forRecommendation(
    book: book,
    currentCatalogVersion: book.catalogVersion,
    theme: personalized ? EmotionTheme.tiredDay : null,
  ).valueOrNull!;
}
