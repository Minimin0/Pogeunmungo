import 'dart:async';

import 'package:flutter/material.dart';

import '../features/audio/domain/audio_controller.dart';
import '../features/audio/domain/scene_audio.dart';
import '../features/rest/domain/rest_timer.dart';
import '../features/rest/presentation/rest_page.dart';

import '../features/book_card/presentation/book_card_screen.dart';
import '../features/book_card/presentation/book_card_view_model.dart';
import '../features/bookshelf/presentation/bookshelf_screen.dart';
import '../features/bookshelf/presentation/bookshelf_view_model.dart';
import '../features/catalog/presentation/book_search_screen.dart';
import '../features/reading_desk/presentation/reading_desk_screen.dart';
import '../features/catalog/presentation/catalog_view_model.dart';
import '../features/recommendation/presentation/another_book_request.dart';
import 'app_services.dart';
import 'route_args.dart';
import 'routes.dart';
import 'theme.dart';

/// 화면이 쓰는 ViewModel을 만들고 첫 읽기를 시작하며 화면이 사라지면 해제한다.
class _Host<T extends ChangeNotifier> extends StatefulWidget {
  const _Host({required this.create, required this.load, required this.build});

  final T Function() create;
  final Future<void> Function(T viewModel) load;
  final Widget Function(BuildContext context, T viewModel) build;

  @override
  State<_Host<T>> createState() => _HostState<T>();
}

class _HostState<T extends ChangeNotifier> extends State<_Host<T>> {
  late final T _viewModel = widget.create();

  @override
  void initState() {
    super.initState();
    widget.load(_viewModel);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.cream,
    body: widget.build(context, _viewModel),
  );
}

/// 도서 검색·감정 서가: 테마와 검색어로 책을 고른다.
Widget bookSearchPage(AppServices services) => _Host<CatalogViewModel>(
  create: () => CatalogViewModel(catalog: services.catalog),
  load: (vm) => vm.load(),
  build: (context, vm) => BookSearchScreen(
    viewModel: vm,
    onSelectBook: (book) => Navigator.of(
      context,
    ).pushNamed(AppRoutes.bookCard, arguments: BookCardArgs(bookId: book.id)),
    onClose: () => Navigator.of(context).maybePop(),
  ),
);

/// 책 카드. 다른 책 추천은 호출한 목록으로 돌아간다.
Widget bookCardPage(AppServices services, BookCardArgs args) =>
    _Host<BookCardViewModel>(
      create: () => BookCardViewModel(
        catalog: services.catalog,
        shelf: services.shelf,
        args: args,
      ),
      load: (vm) => vm.load(),
      build: (context, vm) => BookCardScreen(
        viewModel: vm,
        onClose: () => Navigator.of(context).maybePop(),
        onRequestAnother: () => _findAnotherBook(context),
        onOpenReadingDesk: () =>
            Navigator.of(context)
                .pushNamed(AppRoutes.readingDesk, arguments: args),
      ),
    );

/// 열람 책상(D05). 일어나기는 호출한 카드로, 서점 복귀는 서점 메인(B09)으로 돌아간다.
Widget readingDeskPage(AppServices services, BookCardArgs args) =>
    _Host<BookCardViewModel>(
      create: () => BookCardViewModel(
        catalog: services.catalog,
        shelf: services.shelf,
        args: args,
      ),
      load: (vm) => vm.load(),
      build: (context, vm) => ReadingDeskScreen(
        viewModel: vm,
        onBack: () => Navigator.of(context).maybePop(),
        onRequestAnother: () => _findAnotherBook(context),
        onRest: () => Navigator.of(context).pushNamed(AppRoutes.rest),
        onReturnToShop: () =>
            Navigator.of(context).popUntil((route) => route.isFirst),
      ),
    );

/// D03 → E01. 추천·검색·감정 서가에서 열었다면 그 화면으로 돌아가 화면을 쌓지 않고,
/// 그 밖의 곳(책장·직접 열기)에서 열었다면 검색을 연다.
void _findAnotherBook(BuildContext context) {
  final navigator = Navigator.of(context);
  var found = false;
  AnotherBookRequest? recommendation;
  navigator.popUntil((route) {
    final name = route.settings.name;
    // 추천에서 열었다면 추천 화면으로 돌아가 다른 책을 받는다.
    if (name == AppRoutes.recommendation) {
      found = true;
      if (route.settings.arguments case final AnotherBookRequest request) {
        recommendation = request;
      }
      return true;
    }
    if (name == AppRoutes.bookSearch || name == AppRoutes.emotionShelf) {
      found = true;
      return true;
    }
    return route.isFirst;
  });
  recommendation?.request();
  if (!found) navigator.pushNamed(AppRoutes.bookSearch);
}

/// 나만의 책장. 카드에서 돌아오면 보관 상태가 바뀌었을 수 있어 다시 읽는다.
Widget bookshelfPage(AppServices services) => _Host<BookshelfViewModel>(
  create: () =>
      BookshelfViewModel(shelf: services.shelf, catalog: services.catalog),
  load: (vm) => vm.load(),
  build: (context, vm) => BookshelfScreen(
    viewModel: vm,
    onOpenBook: (bookId) async {
      await Navigator.of(
        context,
      ).pushNamed(AppRoutes.bookCard, arguments: BookCardArgs(bookId: bookId));
      await vm.load();
    },
    onFindBooks: () async {
      await Navigator.of(context).pushNamed(AppRoutes.bookSearch);
      await vm.load();
    },
    onClose: () => Navigator.of(context).maybePop(),
  ),
);

/// 나만의 방(휴식). 앱이 공유하는 [AudioController]를 그대로 쓰고 타이머는 이 화면이 소유한다.
///
/// 장면 BGM이 켜져 있었다면 휴식 화면이 음악 채널을 쓰는 동안 끄고, 화면이 완전히 사라진
/// 뒤(휴식 화면 dispose의 stop 이후)에 이전 장면을 되돌린다.
Widget restPage(AppServices services) => _RestHost(services: services);

class _RestHost extends StatefulWidget {
  const _RestHost({required this.services});

  final AppServices services;

  @override
  State<_RestHost> createState() => _RestHostState();
}

class _RestHostState extends State<_RestHost> {
  static const _background = 'assets/guest_journey/rest_room.png';
  late final AudioScene? _previousScene = widget.services.sceneAudio.current;
  late final RestTimer _timer = RestTimer(
    onFinished: () async {
      final audio = widget.services.audio;
      await audio.stop(AudioChannel.music);
      await audio.stop(AudioChannel.nature);
      audio.setEndsAt(null);
    },
  );

  @override
  void initState() {
    super.initState();
    if (_previousScene != null) {
      unawaited(widget.services.sceneAudio.leave());
    }
  }

  @override
  void dispose() {
    _timer.dispose();
    final scene = _previousScene;
    if (scene != null) {
      final sceneAudio = widget.services.sceneAudio;
      // 같은 프레임에 일어나는 RestPage.dispose 의 stop 이 끝난 뒤에 되돌린다.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (sceneAudio.current == null) unawaited(sceneAudio.enter(scene));
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final track = SceneAudio.defaultTracks[AudioScene.rest]!;
    return RestPage(
      audio: widget.services.audio,
      timer: _timer,
      timerDuration: const Duration(minutes: 15),
      musicSourceId: track.music,
      natureSourceId: track.nature,
      backgroundAsset: _background,
    );
  }
}
