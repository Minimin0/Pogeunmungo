import 'dart:async';

import 'package:flutter/material.dart';

import '../../../shared/app_button.dart';
import '../../audio/domain/audio_controller.dart';
import '../domain/rest_timer.dart';

class RestPage extends StatelessWidget {
  const RestPage({
    required this.audio,
    required this.timer,
    required this.timerDuration,
    this.backgroundAsset,
    this.musicSourceId,
    this.natureSourceId,
    super.key,
  }) : assert(timerDuration > Duration.zero);

  final AudioController audio;
  final RestTimer timer;
  final Duration timerDuration;
  final String? backgroundAsset;
  final String? musicSourceId;
  final String? natureSourceId;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('휴식 공간')),
    body: Stack(
      children: [
        if (backgroundAsset != null)
          Positioned.fill(
            child: Image.asset(backgroundAsset!, fit: BoxFit.cover),
          ),
        if (backgroundAsset != null)
          Positioned.fill(
            child: ColoredBox(color: Colors.white.withValues(alpha: 0.75)),
          ),
        SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([audio, timer]),
            builder: (context, _) => ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text('편하게 쉬어가세요.'),
                const SizedBox(height: 20),
                _channel('음악', AudioChannel.music, musicSourceId),
                _channel('자연음', AudioChannel.nature, natureSourceId),
                SwitchListTile(
                  title: const Text('전체 음소거'),
                  value: audio.stateOf(AudioChannel.music).muted,
                  onChanged: (value) => _run(audio.setMuted(value)),
                ),
                const SizedBox(height: 16),
                Text(
                  timer.endsAt == null
                      ? '휴식 타이머가 꺼져 있어요.'
                      : '종료 예정: ${TimeOfDay.fromDateTime(timer.endsAt!.toLocal()).format(context)}',
                ),
                AppButton(
                  label: timer.endsAt == null ? '타이머 시작' : '타이머 취소',
                  onPressed: () {
                    if (timer.endsAt == null) {
                      timer.start(timerDuration);
                      audio.setEndsAt(timer.endsAt);
                    } else {
                      timer.cancel();
                      audio.setEndsAt(null);
                    }
                  },
                ),
                if (timer.errorCode != null)
                  const Text('타이머 종료 후 오디오를 멈추지 못했어요.'),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _channel(String label, AudioChannel channel, String? sourceId) {
    final state = audio.stateOf(channel);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        AppButton(
          label: state.phase == AudioPhase.playing
              ? '$label 일시정지'
              : '$label 재생',
          onPressed: sourceId == null
              ? null
              : () => _run(
                  state.phase == AudioPhase.playing
                      ? audio.pause(channel)
                      : state.phase == AudioPhase.paused
                      ? audio.resume(channel)
                      : audio.play(channel, sourceId),
                ),
        ),
        if (state.phase == AudioPhase.playing ||
            state.phase == AudioPhase.paused)
          TextButton(
            onPressed: () => _run(audio.stop(channel)),
            child: Text('$label 정지'),
          ),
        Slider(
          value: state.volume,
          onChanged: (value) => _run(audio.setVolume(channel, value)),
          semanticFormatterCallback: (value) =>
              '$label 음량 ${(value * 100).round()}퍼센트',
        ),
        if (state.phase == AudioPhase.error)
          Text('$label 재생에 실패했어요. 다시 시도해 주세요.'),
        const SizedBox(height: 12),
      ],
    );
  }

  void _run(Future<void> action) {
    // AudioController exposes failures in AudioState for the visible retry UI.
    unawaited(action.catchError((Object _) {}));
  }
}
