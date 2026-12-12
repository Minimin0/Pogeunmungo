import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/shop_atmosphere.dart';

/// 서점 배경 위에 깔리는 시간대 조명·창문 색조.
///
/// 낮에는 원래 디자인을 그대로 두고, 아침·저녁·밤에만 창가가 위쪽부터
/// 물드는 부드러운 색조를 얹는다. 터치 입력은 막지 않으며 기기 시각을
/// 1분마다 확인해 머무는 동안에도 자연스럽게 바뀐다.
class ShopAtmosphereOverlay extends StatefulWidget {
  const ShopAtmosphereOverlay({this.now = DateTime.now, super.key});

  final DateTime Function() now;

  @override
  State<ShopAtmosphereOverlay> createState() => _ShopAtmosphereOverlayState();
}

class _ShopAtmosphereOverlayState extends State<ShopAtmosphereOverlay> {
  late ShopTimeOfDay _phase = ShopAtmosphere.phaseAt(widget.now());
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      final next = ShopAtmosphere.phaseAt(widget.now());
      if (mounted && next != _phase) setState(() => _phase = next);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static const _tints = {
    ShopTimeOfDay.morning: [Color(0x2EFFF1C9), Color(0x0AFFF1C9)],
    ShopTimeOfDay.evening: [Color(0x38FF8A3D), Color(0x1AB04A1E)],
    ShopTimeOfDay.night: [Color(0x800E1B3D), Color(0x4D1B1030)],
  };

  @override
  Widget build(BuildContext context) {
    final colors = _tints[_phase];
    // 낮에도 항상 Positioned여야 한다. 위치 없는 자식이 생기면 Stack이 0 크기로
    // 줄어들어 서점 공간이 사라진다.
    if (colors == null) {
      return const Positioned.fill(
        key: Key('shop_atmosphere_day'),
        child: SizedBox.shrink(),
      );
    }
    return Positioned.fill(
      key: Key('shop_atmosphere_${_phase.name}'),
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              key: const Key('shop_atmosphere_tint'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: colors,
                ),
              ),
            ),
            if (_phase == ShopTimeOfDay.night)
              const DecoratedBox(
                key: Key('shop_atmosphere_lamp'),
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.35),
                    radius: 0.9,
                    colors: [Color(0x26FFB75A), Color(0x00FFB75A)],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
