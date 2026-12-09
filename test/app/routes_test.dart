import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/pogeunmungo_app.dart';
import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/app/routes.dart';
import 'package:pogeunmungo/shared/space/interaction_id.dart';

Future<void> openRoute(
  WidgetTester tester,
  String name, {
  Object? arguments,
}) async {
  await tester.pumpWidget(const PogeunmungoApp());
  final context = tester.element(find.text('서점에 들어가기'));
  Navigator.of(context).pushNamed(name, arguments: arguments);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('product app hides the debug banner', (tester) async {
    await tester.pumpWidget(const PogeunmungoApp());
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .debugShowCheckedModeBanner,
      isFalse,
    );
  });

  group('AppRoutes', () {
    test('keeps the existing route names', () {
      expect(AppRoutes.space, '/');
      expect(AppRoutes.auth, '/auth');
      expect(AppRoutes.librarian, '/librarian');
      expect(AppRoutes.recommendation, '/recommendation');
      expect(AppRoutes.bookshelf, '/bookshelf');
      expect(AppRoutes.rest, '/rest');
      expect(AppRoutes.togetherRoom, '/together-room');
    });

    test('adds the settings route (K01 entry)', () {
      expect(AppRoutes.settings, '/settings');
    });

    test('adds the routes of the shared contract', () {
      expect(AppRoutes.entrance, '/entrance');
      expect(AppRoutes.bookSearch, '/book-search');
      expect(AppRoutes.emotionShelf, '/emotion-shelf');
      expect(AppRoutes.readingDesk, '/reading-desk');
      expect(AppRoutes.bookCard, '/book-card');
    });

    test('maps every interaction area to a route', () {
      expect(
        {for (final i in InteractionId.values) i: AppRoutes.routeFor(i)},
        {
          InteractionId.librarianCounter: AppRoutes.librarian,
          InteractionId.emotionShelf: AppRoutes.emotionShelf,
          InteractionId.readingDesk: AppRoutes.readingDesk,
          InteractionId.myBookshelf: AppRoutes.bookshelf,
          InteractionId.myRoom: AppRoutes.rest,
          InteractionId.togetherRoom: AppRoutes.togetherRoom,
          InteractionId.exit: AppRoutes.entrance,
        },
      );
    });
  });

  group('route registration', () {
    testWidgets('every interaction route opens a screen and returns', (
      tester,
    ) async {
      // 책장·감정 서가는 실제 화면이 연결되었다(screen_wiring_test). 나머지는 자리표시.
      const implemented = {
        InteractionId.myBookshelf,
        InteractionId.emotionShelf,
        InteractionId.readingDesk,
        InteractionId.myRoom, // 나만의 방 (screen_wiring_test)
        InteractionId.togetherRoom, // 함께 듣는 방
      };
      for (final interaction in InteractionId.values) {
        if (implemented.contains(interaction)) continue;
        await openRoute(tester, AppRoutes.routeFor(interaction));
        expect(find.text('준비 중입니다'), findsOneWidget, reason: interaction.id);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('서점에 들어가기'), findsOneWidget);
      }
    });

    testWidgets('the new routes show their titles', (tester) async {
      const titles = {AppRoutes.entrance: '서점 입장', AppRoutes.settings: '설정'};
      for (final entry in titles.entries) {
        await openRoute(tester, entry.key);
        expect(find.text(entry.value), findsOneWidget, reason: entry.key);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('the book card opens with typed arguments', (tester) async {
      await openRoute(
        tester,
        AppRoutes.bookCard,
        arguments: BookCardArgs(bookId: '11111111-1111-4111-8111-111111111111'),
      );

      // 번들 카탈로그에 없는 ID라도 오류 화면이 아니라 책 카드 화면이 열린다.
      expect(find.text('화면을 찾을 수 없습니다'), findsNothing);
      expect(find.byKey(const Key('book_card_close')), findsOneWidget);
    });

    testWidgets('the book card without arguments is a recoverable error', (
      tester,
    ) async {
      await openRoute(tester, AppRoutes.bookCard);

      expect(find.text('화면을 찾을 수 없습니다'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('서점에 들어가기'), findsOneWidget);
    });

    testWidgets('the book card with wrong argument type is an error', (
      tester,
    ) async {
      await openRoute(
        tester,
        AppRoutes.bookCard,
        arguments: '11111111-1111-4111-8111-111111111111',
      );

      expect(find.text('화면을 찾을 수 없습니다'), findsOneWidget);
    });
  });
}
