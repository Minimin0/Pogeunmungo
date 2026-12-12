import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/guest_journey_page.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/features/space/domain/shop_atmosphere.dart';
import 'package:pogeunmungo/features/space/presentation/shop_atmosphere_overlay.dart';
import 'package:pogeunmungo/features/space/presentation/space_view.dart';

DateTime _at(int h, [int m = 0]) => DateTime(2026, 12, 8, h, m);

void main() {
  group('ShopTimeOfDay', () {
    test('기기 시각을 아침·낮·저녁·밤으로 나눈다', () {
      expect(ShopAtmosphere.phaseAt(_at(4, 59)), ShopTimeOfDay.night);
      expect(ShopAtmosphere.phaseAt(_at(5)), ShopTimeOfDay.morning);
      expect(ShopAtmosphere.phaseAt(_at(10, 59)), ShopTimeOfDay.morning);
      expect(ShopAtmosphere.phaseAt(_at(11)), ShopTimeOfDay.day);
      expect(ShopAtmosphere.phaseAt(_at(16, 59)), ShopTimeOfDay.day);
      expect(ShopAtmosphere.phaseAt(_at(17)), ShopTimeOfDay.evening);
      expect(ShopAtmosphere.phaseAt(_at(19, 59)), ShopTimeOfDay.evening);
      expect(ShopAtmosphere.phaseAt(_at(20)), ShopTimeOfDay.night);
      expect(ShopAtmosphere.phaseAt(_at(0)), ShopTimeOfDay.night);
      expect(ShopAtmosphere.phaseAt(_at(23, 59)), ShopTimeOfDay.night);
    });

    test('시간대마다 다른 인사말을 주고 재촉하지 않는다', () {
      final greetings = {
        for (final phase in ShopTimeOfDay.values)
          ShopAtmosphere.greetingFor(phase),
      };
      expect(greetings.length, ShopTimeOfDay.values.length);
      for (final text in greetings) {
        expect(text.trim(), isNotEmpty);
        expect(text, isNot(contains('!')));
      }
    });
  });

  group('ShopAtmosphereOverlay', () {
    Widget host(DateTime Function() now) => MaterialApp(
      home: Stack(children: [ShopAtmosphereOverlay(now: now)]),
    );

    testWidgets('낮에는 원래 서점 디자인을 그대로 둔다', (tester) async {
      await tester.pumpWidget(host(() => _at(13)));
      expect(find.byKey(const Key('shop_atmosphere_day')), findsOneWidget);
      expect(find.byKey(const Key('shop_atmosphere_tint')), findsNothing);
    });

    for (final entry in {
      ShopTimeOfDay.morning: 8,
      ShopTimeOfDay.evening: 18,
      ShopTimeOfDay.night: 22,
    }.entries) {
      testWidgets('${entry.key.name}에는 입력을 막지 않는 조명·창문 색조가 깔린다', (
        tester,
      ) async {
        await tester.pumpWidget(host(() => _at(entry.value)));
        expect(
          find.byKey(Key('shop_atmosphere_${entry.key.name}')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('shop_atmosphere_tint')), findsOneWidget);
        expect(
          find.ancestor(
            of: find.byKey(const Key('shop_atmosphere_tint')),
            matching: find.byType(IgnorePointer),
          ),
          findsWidgets,
        );
      });
    }

    testWidgets('머무는 동안 시각이 바뀌면 분위기도 따라 바뀐다', (tester) async {
      var now = _at(16, 59);
      await tester.pumpWidget(host(() => now));
      expect(find.byKey(const Key('shop_atmosphere_day')), findsOneWidget);
      now = _at(17, 1);
      await tester.pump(const Duration(minutes: 1));
      expect(find.byKey(const Key('shop_atmosphere_evening')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('낮에도 서점 공간이 화면을 채운다(Stack이 줄어들지 않는다)', (tester) async {
    final catalog = LocalCatalogRepository(
      loader: () async => '{"catalogVersion":"test-empty","books":[]}',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GuestJourneyPage(catalog: catalog, clock: () => _at(13)),
      ),
    );
    await tester.tap(find.text('서점에 들어가기'));
    await tester.pump();
    expect(find.byKey(const Key('space_character')), findsOneWidget);
    expect(tester.getSize(find.byType(SpaceView)).width, greaterThan(100));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('서점 상단에 시간대 인사말이 보이고 원래 메뉴는 유지된다', (tester) async {
    final catalog = LocalCatalogRepository(
      loader: () async => '{"catalogVersion":"test-empty","books":[]}',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GuestJourneyPage(catalog: catalog, clock: () => _at(22)),
      ),
    );
    await tester.tap(find.text('서점에 들어가기'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text(ShopAtmosphere.greetingFor(ShopTimeOfDay.night)),
      findsOneWidget,
    );
    expect(find.byKey(const Key('shop_atmosphere_night')), findsOneWidget);
    expect(find.text('포근문고'), findsOneWidget);
    expect(find.text('책 찾기'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
