import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'space_model.dart';

class SpacePocPage extends StatefulWidget {
  const SpacePocPage({super.key});

  @override
  State<SpacePocPage> createState() => _SpacePocPageState();
}

class _SpacePocPageState extends State<SpacePocPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final model = SpaceModel();
  late final Ticker ticker = createTicker(_tick);
  Duration? previousTick;
  Offset joystick = Offset.zero;
  Offset? target;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _stop();
  }

  void _start() {
    if (!ticker.isActive) {
      previousTick = null;
      ticker.start();
    }
  }

  void _stop() {
    ticker.stop();
    previousTick = null;
    if (mounted) {
      setState(() {
        joystick = Offset.zero;
        target = null;
      });
    }
  }

  void _tick(Duration elapsed) {
    final before = previousTick;
    previousTick = elapsed;
    if (before == null) return;
    final seconds = (elapsed - before).inMicroseconds / 1000000;
    final destination = target;
    final input = joystick != Offset.zero
        ? joystick
        : destination == null
        ? Offset.zero
        : destination - model.position;
    if (input == Offset.zero) {
      ticker.stop();
      return;
    }
    final prior = model.position;
    final distance = input.distance;
    final step = SpaceModel.speed * seconds;
    model.move(
      destination != null && joystick == Offset.zero
          ? input / distance * (distance < step ? distance / step : 1)
          : input,
      seconds,
    );
    if (destination != null &&
        joystick == Offset.zero &&
        ((model.position - destination).distance < 0.005 ||
            model.position == prior)) {
      target = null;
      ticker.stop();
    }
    if (model.position != prior) setState(() {});
  }

  void _updateJoystick(Offset local) {
    final delta = (local - const Offset(50, 50)) / 40;
    final value = delta.distance > 1 ? delta / delta.distance : delta;
    setState(() {
      target = null;
      joystick = value;
    });
    _start();
  }

  void _setTarget(Offset local, Size size) {
    final point = Offset(local.dx / size.width, local.dy / size.height);
    if (!model.canStandAt(point)) return;
    setState(() => target = point);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('POC-01 · 공간 이동')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('도형은 검증용입니다. 바닥을 누르거나 조이스틱을 움직이세요.'),
            const SizedBox(height: 12),
            AspectRatio(
              aspectRatio: 1.25,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = constraints.biggest;
                  final layers = <(double, Widget)>[
                    for (final (rect, label, color) in [
                      (SpaceModel.obstacles[0], '책장', Colors.brown.shade400),
                      (SpaceModel.obstacles[1], '휴식', Colors.green.shade400),
                    ])
                      (
                        rect.bottom,
                        Positioned(
                          key: Key('furniture-$label'),
                          left: rect.left * size.width,
                          top: rect.top * size.height,
                          width: rect.width * size.width,
                          height: rect.height * size.height,
                          child: ColoredBox(
                            color: color,
                            child: Center(child: Text(label)),
                          ),
                        ),
                      ),
                    (
                      model.position.dy,
                      Positioned(
                        key: const Key('avatar-layer'),
                        left: model.position.dx * size.width - 12,
                        top: model.position.dy * size.height - 12,
                        child: Semantics(
                          label: '캐릭터 ${model.facing.name}',
                          child: const CircleAvatar(
                            radius: 12,
                            child: Icon(Icons.person, size: 16),
                          ),
                        ),
                      ),
                    ),
                  ]..sort((a, b) => a.$1.compareTo(b.$1));
                  return GestureDetector(
                    key: const Key('space-floor'),
                    onTapDown: (details) =>
                        _setTarget(details.localPosition, size),
                    child: Stack(
                      children: [
                        const ColoredBox(
                          color: Color(0xFFE7D4AE),
                          child: SizedBox.expand(),
                        ),
                        Positioned(
                          left: size.width * 0.38,
                          top: size.height * 0.12,
                          width: size.width * 0.24,
                          child: const ColoredBox(
                            color: Color(0xFF9F7A60),
                            child: Center(child: Text('사서')),
                          ),
                        ),
                        for (final layer in layers) layer.$2,
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '좌표 ${model.position.dx.toStringAsFixed(3)}, ${model.position.dy.toStringAsFixed(3)}',
              key: const Key('space-position'),
            ),
            Text('가까운 상호작용: ${model.nearbyInteraction ?? '없음'}'),
            if (model.nearbyInteraction != null)
              ElevatedButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${model.nearbyInteraction} 상호작용 확인')),
                ),
                child: Text('${model.nearbyInteraction} 상호작용'),
              ),
            const SizedBox(height: 12),
            Center(
              child: GestureDetector(
                key: const Key('space-joystick'),
                onPanStart: (details) => _updateJoystick(details.localPosition),
                onPanUpdate: (details) =>
                    _updateJoystick(details.localPosition),
                onPanEnd: (_) => _stop(),
                onPanCancel: _stop,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD8C6AD),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Transform.translate(
                      offset: joystick * 28,
                      child: const CircleAvatar(
                        radius: 20,
                        child: Icon(Icons.circle, size: 12),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final name in SpaceModel.interactions.keys)
                  TextButton(
                    onPressed: () => ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('$name 직접 접근'))),
                    child: Text(name),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
