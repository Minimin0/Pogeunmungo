import 'package:flutter/widgets.dart';

import 'sfx_player.dart';

/// 위젯 트리에 [SfxPlayer]를 주입한다. 앱 루트에서 감싸면 모든 화면이
/// `SfxScope.of(context).play(...)`로 효과음을 요청한다.
///
/// scope가 없으면 [NoopSfxPlayer]를 돌려주므로 화면과 위젯 테스트는 별도 설정
/// 없이 동작한다.
class SfxScope extends InheritedWidget {
  const SfxScope({required this.player, required super.child, super.key});

  final SfxPlayer player;

  static SfxPlayer of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SfxScope>()?.player ??
      const NoopSfxPlayer();

  @override
  bool updateShouldNotify(SfxScope oldWidget) =>
      !identical(player, oldWidget.player);
}
