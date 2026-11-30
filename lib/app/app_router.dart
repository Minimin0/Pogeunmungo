import 'package:flutter/material.dart';

import '../shared/feature_placeholder.dart';
import 'route_args.dart';
import 'routes.dart';

/// 인자가 필요한 라우트를 만든다. 인자가 없거나 타입이 다르면 null을 돌려줘
/// `onUnknownRoute`의 복구 가능한 오류 화면으로 이어진다.
Route<void>? generateAppRoute(RouteSettings settings) {
  if (settings.name == AppRoutes.bookCard &&
      settings.arguments is BookCardArgs) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const FeaturePlaceholder(title: '책 카드'),
    );
  }
  return null;
}
