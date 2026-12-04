import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/dialogue_machine.dart';

enum _MongleClip {
  idle(4, 360, true),
  greet(4, 220, false),
  nod(4, 220, false),
  talk(6, 150, true),
  neutral(1, 360, false),
  happy(1, 360, false),
  sad(1, 360, false),
  think(1, 360, false);

  const _MongleClip(this.frames, this.durationMs, this.loop);
  final int frames;
  final int durationMs;
  final bool loop;

  String frame(int index) =>
      'assets/images/characters/animation/frames/mongle/${frames == 1 ? 'expression_$name' : name}/${index.toString().padLeft(2, '0')}.png';
}

/// Plays only the unmodified, pivot-aligned frames from Team Handoff V2.
class MongleAnimation extends StatefulWidget {
  const MongleAnimation({
    required this.state,
    required this.revealing,
    required this.reducedMotion,
    required this.fallbackAsset,
    super.key,
  });

  final DialogueState state;
  final bool revealing;
  final bool reducedMotion;
  final String fallbackAsset;

  @override
  State<MongleAnimation> createState() => _MongleAnimationState();
}

class _MongleAnimationState extends State<MongleAnimation> {
  _MongleClip _clip = _MongleClip.greet;
  int _frame = 0;
  Timer? _timer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _start(_clip);
    }
  }

  @override
  void didUpdateWidget(MongleAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion) {
      _timer?.cancel();
      return;
    }
    if (oldWidget.reducedMotion) {
      _start(_select());
    } else if (oldWidget.state != widget.state) {
      _start(_select(stateChanged: true));
    } else if (oldWidget.revealing != widget.revealing &&
        _clip != _MongleClip.greet &&
        _clip != _MongleClip.nod) {
      _start(_select());
    }
  }

  _MongleClip _select({bool stateChanged = false}) {
    if (widget.state == DialogueState.safetyGuidance) return _MongleClip.sad;
    if (widget.state == DialogueState.completed) return _MongleClip.neutral;
    if (widget.state == DialogueState.recommendation) return _MongleClip.happy;
    if (stateChanged &&
        (widget.state == DialogueState.purposeSelection ||
            widget.state == DialogueState.clarification)) {
      return _MongleClip.nod;
    }
    if (widget.revealing) return _MongleClip.talk;
    if (widget.state == DialogueState.emotionInput ||
        widget.state == DialogueState.retry) {
      return _MongleClip.think;
    }
    return _MongleClip.idle;
  }

  void _start(_MongleClip clip) {
    _timer?.cancel();
    _clip = clip;
    _frame = 0;
    if (widget.reducedMotion) return;
    for (var frame = 0; frame < clip.frames; frame++) {
      unawaited(precacheImage(AssetImage(clip.frame(frame)), context));
    }
    if (clip.frames == 1) return;
    _timer = Timer.periodic(Duration(milliseconds: clip.durationMs), (_) {
      if (!mounted) return;
      if (_frame + 1 == clip.frames && !clip.loop) {
        setState(() => _start(_select()));
      } else {
        setState(() => _frame = (_frame + 1) % clip.frames);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.reducedMotion ? _select() : _clip;
    final path = clip.frame(widget.reducedMotion ? 0 : _frame);
    return Image.asset(
      path,
      key: ValueKey('mongle_${clip.name}_${widget.reducedMotion ? 0 : _frame}'),
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => Image.asset(
        widget.fallbackAsset,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const Icon(Icons.person_outline),
      ),
    );
  }
}
