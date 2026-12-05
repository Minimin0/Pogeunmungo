import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../domain/heading.dart';
import '../domain/space_movement.dart';
import '../domain/world_point.dart';

/// 공간 화면의 상태. 조이스틱 입력과 바닥 터치를 받아 [SpaceMovement]를 프레임
/// 단위로 진행하고, **보이는 상태가 바뀐 프레임에만** 알린다.
///
/// 위젯은 ticker가 주는 경과 시간을 [tick]에 그대로 넘긴다. 시간은 이전 tick과의
/// **차이**로만 쓰며, 앱 비활성화 뒤 첫 tick은 기준 시각만 잡아 순간이동을 막는다.
class SpaceViewModel extends ChangeNotifier {
  SpaceViewModel({required this.movement});

  final SpaceMovement movement;

  Offset _joystick = Offset.zero;
  Duration? _lastElapsed;
  bool _disposed = false;
  bool _isMoving = false;
  double _walkSeconds = 0;

  WorldPoint get position => movement.position;
  Facing get facing => movement.facing;
  Heading get heading => movement.heading;

  /// 직전 tick에서 실제로 위치가 바뀌었는지(벽에 막혀 제자리면 false).
  bool get isMoving => _isMoving;

  /// 연속으로 걷는 시간(초). 서면 0으로 돌아가 걷기 프레임이 처음부터 시작한다.
  double get walkSeconds => _walkSeconds;
  String? get nearbyInteractionId => movement.nearbyInteractionId;
  WorldPoint? get target => movement.target;

  /// 현재 조이스틱 입력(영 벡터면 놓은 상태).
  Offset get joystick => _joystick;

  /// 조이스틱 입력을 바꾼다. 비유한 값은 무시하고 같은 값이면 알리지 않는다.
  void setJoystick(Offset value) {
    if (_disposed || !value.dx.isFinite || !value.dy.isFinite) return;
    if (value == _joystick) return;
    _joystick = value;
    notifyListeners();
  }

  void releaseJoystick() => setJoystick(Offset.zero);

  /// 바닥 터치 목표로 걷기 시작한다. 설 수 없는 곳이면 false.
  bool walkTo(WorldPoint point) {
    if (_disposed) return false;
    final accepted = movement.walkTo(point);
    if (accepted) notifyListeners();
    return accepted;
  }

  /// ticker의 경과 시간 [elapsed]로 한 프레임을 진행한다.
  void tick(Duration elapsed) {
    if (_disposed) return;
    final last = _lastElapsed;
    if (last == null) {
      _lastElapsed = elapsed;
      return;
    }
    if (elapsed <= last) return;
    _lastElapsed = elapsed;
    final seconds =
        (elapsed - last).inMicroseconds / Duration.microsecondsPerSecond;

    final before = (position, heading, nearbyInteractionId, _isMoving);
    movement.advance(_joystick, seconds);
    _isMoving = position != before.$1;
    _walkSeconds = _isMoving ? _walkSeconds + seconds : 0;
    final after = (position, heading, nearbyInteractionId, _isMoving);
    if (before != after) notifyListeners();
  }

  /// 앱이 비활성화될 때 입력을 모두 풀고 시간 기준을 버린다. 돌아온 뒤 첫 tick은
  /// 기준 시각만 다시 잡는다.
  void onAppInactive() {
    if (_disposed) return;
    final hadInput = _joystick != Offset.zero || movement.target != null;
    _joystick = Offset.zero;
    _isMoving = false;
    _walkSeconds = 0;
    movement.releaseInput();
    _lastElapsed = null;
    if (hadInput) notifyListeners();
  }

  /// 여러 번 호출해도 안전하다(소유자가 방어적으로 한 번 더 해제하는 경우).
  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }
}
