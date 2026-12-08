import 'dart:async';

import 'package:flutter/material.dart';

import '../../audio/domain/audio_controller.dart';
import '../domain/rest_timer.dart';

/// 기존 휴식 타이머를 나만의 방의 공유 오디오 컨트롤러에 연결한다.
class MyRoomTimerControl extends StatefulWidget {
  const MyRoomTimerControl({required this.audio, super.key});

  final AudioController audio;

  @override
  State<MyRoomTimerControl> createState() => _MyRoomTimerControlState();
}

class _MyRoomTimerControlState extends State<MyRoomTimerControl>
    with WidgetsBindingObserver {
  late final RestTimer _timer = RestTimer(
    onFinished: () async {
      try {
        await widget.audio.fadeOutAndStopRest();
      } finally {
        widget.audio.setEndsAt(null);
      }
    },
  );
  int _minutes = 15;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_timer.check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.dispose();
    widget.audio.setEndsAt(null);
    super.dispose();
  }

  void _open() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => StatefulBuilder(
      builder: (context, refresh) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: ListenableBuilder(
            listenable: _timer,
            builder: (context, _) => SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('휴식 타이머', style: TextStyle(fontSize: 20)),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final minutes in [15, 30, 60])
                        ChoiceChip(
                          label: Text('$minutes분'),
                          selected: _minutes == minutes,
                          onSelected: _timer.endsAt != null || _timer.isPaused
                              ? null
                              : (_) => refresh(() => _minutes = minutes),
                        ),
                    ],
                  ),
                  Text(
                    _timer.isPaused
                        ? '타이머 일시정지: ${(_timer.remaining.inSeconds + 59) ~/ 60}분 남음'
                        : _timer.endsAt != null
                        ? '종료 예정: ${TimeOfDay.fromDateTime(_timer.endsAt!.toLocal()).format(context)}'
                        : _timer.completed
                        ? '휴식 타이머가 종료됐어요.'
                        : '휴식 타이머가 꺼져 있어요.',
                  ),
                  FilledButton(
                    onPressed: () {
                      if (_timer.isPaused) {
                        _timer.resume();
                      } else if (_timer.endsAt == null) {
                        _timer.start(Duration(minutes: _minutes));
                      } else {
                        _timer.pause();
                      }
                      widget.audio.setEndsAt(_timer.endsAt);
                    },
                    child: Text(
                      _timer.isPaused
                          ? '타이머 재개'
                          : _timer.endsAt == null
                          ? '타이머 시작'
                          : '타이머 일시정지',
                    ),
                  ),
                  if (_timer.endsAt != null || _timer.isPaused)
                    TextButton(
                      onPressed: () {
                        _timer.cancel();
                        widget.audio.setEndsAt(null);
                      },
                      child: const Text('타이머 취소'),
                    ),
                  if (_timer.errorCode != null)
                    const Text('타이머 종료 후 오디오를 멈추지 못했어요.'),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('닫기'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: IconButton.filledTonal(
      key: const Key('my_room_timer'),
      tooltip: '휴식 타이머',
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      onPressed: _open,
      icon: const Icon(Icons.timer_outlined),
    ),
  );
}
