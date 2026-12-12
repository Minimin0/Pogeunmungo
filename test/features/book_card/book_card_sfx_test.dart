import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/route_args.dart';
import 'package:pogeunmungo/app/theme.dart';
import 'package:pogeunmungo/features/book_card/presentation/book_card_screen.dart';
import 'package:pogeunmungo/features/book_card/presentation/book_card_view_model.dart';
import 'package:pogeunmungo/features/bookshelf/data/memory_bookshelf_repository.dart';
import 'package:pogeunmungo/features/catalog/data/local_catalog_repository.dart';
import 'package:pogeunmungo/shared/audio/sfx_id.dart';
import 'package:pogeunmungo/shared/audio/sfx_scope.dart';

import '../../support/recording_sfx_player.dart';

const _id = '11111111-1111-4111-8111-111111111111';

Future<RecordingSfxPlayer> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final catalog = LocalCatalogRepository(
    loader: () async =>
        File('test/fixtures/catalog_synthetic.json').readAsStringSync(),
  );
  final shelf = MemoryBookshelfRepository(
    catalog: catalog,
    userChanges: const Stream<String?>.empty(),
  );
  addTearDown(shelf.dispose);
  final vm = BookCardViewModel(
    catalog: catalog,
    shelf: shelf,
    args: BookCardArgs(bookId: _id),
  );
  addTearDown(vm.dispose);
  final sfx = RecordingSfxPlayer();
  await tester.pumpWidget(
    SfxScope(
      player: sfx,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: BookCardScreen(viewModel: vm)),
      ),
    ),
  );
  await vm.load();
  await tester.pumpAndSettle();
  return sfx;
}

void main() {
  testWidgets('카드를 뒤집으면 책장 넘김 소리를 요청한다', (tester) async {
    final sfx = await _pump(tester);
    await tester.tap(find.byKey(const Key('book_card_flip')));
    await tester.pumpAndSettle();
    expect(sfx.played, [SfxId.pageTurn]);
  });

  testWidgets('책장에 보관하면 책을 꽂는 소리를 요청한다', (tester) async {
    final sfx = await _pump(tester);
    await tester.tap(find.byKey(const Key('book_card_flip')));
    await tester.pumpAndSettle();
    sfx.played.clear();
    await tester.tap(find.byKey(const Key('book_card_save')));
    await tester.pumpAndSettle();
    expect(sfx.played, [SfxId.shelveBook]);
  });
}
