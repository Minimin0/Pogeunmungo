import 'package:flutter/foundation.dart';

import '../domain/guest_nickname.dart';

/// 서점 입장 화면의 상태. 비로그인 입장에 쓸 랜덤 닉네임을 정하고, 입장은 **한 번만**
/// 처리한다(연속 탭으로 두 번 입장하지 않게).
///
/// 닉네임은 메모리에서만 쓰며 서버 계정이나 프로필을 만들지 않는다.
class EntranceViewModel extends ChangeNotifier {
  EntranceViewModel({GuestNicknameGenerator? generator})
    : _generator = generator ?? GuestNicknameGenerator() {
    _nickname = _generator.next();
  }

  final GuestNicknameGenerator _generator;
  late String _nickname;
  bool _entered = false;
  bool _disposed = false;

  String get nickname => _nickname;
  bool get hasEntered => _entered;

  /// 닉네임을 다시 뽑는다. 직전 닉네임과는 항상 다르다. 입장한 뒤에는 바꾸지 않는다.
  void reroll() {
    if (_disposed || _entered) return;
    var next = _generator.next();
    for (var i = 0; i < 20 && next == _nickname; i++) {
      next = _generator.next();
    }
    _nickname = next;
    notifyListeners();
  }

  /// 입장한다. 처음 호출하면 닉네임을 돌려주고, 이미 입장했으면 null이다.
  String? enter() {
    if (_disposed || _entered) return null;
    _entered = true;
    notifyListeners();
    return _nickname;
  }

  /// 여러 번 호출해도 안전하다.
  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }
}
