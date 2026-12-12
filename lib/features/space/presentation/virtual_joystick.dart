import 'package:flutter/material.dart';

import '../../../app/theme.dart';

/// 화면 위의 가상 조이스틱. 손가락 위치를 중심 기준 **단위 벡터(길이 ≤ 1)**로
/// 바꿔 [onChanged]로 알린다. 화면 아래쪽이 +y로 월드 좌표와 같다.
///
/// - 터치가 닿는 즉시 보고하며(제스처 슬롭 대기 없음) 이동할 때마다 보고한다.
/// - 중심에서 [deadZone] 비율 안은 영 벡터로 본다.
/// - 놓거나(up) 취소되면 영 벡터를 보고한다.
/// - 첫 손가락만 추적하고 다른 손가락은 무시한다.
class VirtualJoystick extends StatefulWidget {
  const VirtualJoystick({
    required this.onChanged,
    this.size = 120,
    this.deadZone = 0.1,
    this.semanticLabel = '이동 조이스틱',
    super.key,
  });

  final ValueChanged<Offset> onChanged;

  /// 바깥 원의 지름(논리 픽셀).
  final double size;

  /// 영 벡터로 보는 반경 비율(0~1).
  final double deadZone;

  final String semanticLabel;

  @override
  State<VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<VirtualJoystick>
    with WidgetsBindingObserver {
  int? _pointer;
  Offset _value = Offset.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled && _pointer != null) {
      _pointer = null;
      _value = Offset.zero;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onChanged(Offset.zero);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _pointer != null) _release();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  double get _radius => widget.size / 2;
  double get _knobSize => widget.size * 0.4;

  void _update(Offset local) {
    var vector = (local - Offset(_radius, _radius)) / _radius;
    if (vector.distance > 1) vector = vector / vector.distance;
    if (vector.distance < widget.deadZone) vector = Offset.zero;
    setState(() => _value = vector);
    widget.onChanged(vector);
  }

  void _release() {
    _pointer = null;
    setState(() => _value = Offset.zero);
    widget.onChanged(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final travel = _radius - _knobSize / 2;
    return Semantics(
      label: widget.semanticLabel,
      container: true,
      child: ExcludeSemantics(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (_pointer != null) return;
            _pointer = event.pointer;
            _update(event.localPosition);
          },
          onPointerMove: (event) {
            if (event.pointer == _pointer) _update(event.localPosition);
          },
          onPointerUp: (event) {
            if (event.pointer == _pointer) _release();
          },
          onPointerCancel: (event) {
            if (event.pointer == _pointer) _release();
          },
          child: SizedBox(
            key: const Key('virtual_joystick'),
            width: widget.size,
            height: widget.size,
            child: AnimatedOpacity(
              key: const Key('virtual_joystick_visual'),
              opacity: _pointer == null ? 0 : 1,
              duration: Duration(milliseconds: _pointer == null ? 220 : 90),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cream.withValues(alpha: 0.55),
                  border: Border.all(
                    color: AppColors.warmBrown.withValues(alpha: 0.6),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Transform.translate(
                    offset: _value * travel,
                    child: Container(
                      key: const Key('virtual_joystick_knob'),
                      width: _knobSize,
                      height: _knobSize,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.warmBrown,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
