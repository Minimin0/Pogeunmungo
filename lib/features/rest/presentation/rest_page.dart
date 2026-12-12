import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/app_button.dart';
import '../../audio/domain/audio_controller.dart';
import '../domain/rest_timer.dart';
import '../../../shared/audio/sfx_id.dart';
import '../../../shared/audio/sfx_scope.dart';

class RestPage extends StatefulWidget {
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
  State<RestPage> createState() => _RestPageState();
}

class _RestPageState extends State<RestPage> with WidgetsBindingObserver {
  static const _lpDisc = 'assets/images/ui/lp_player/lp_disc_base_3x.png';
  static const _lpLabel = 'assets/images/ui/lp_player/lp_label_01_3x.png';
  static const _timerChoices = [15, 30, 60];
  late Duration _selectedTimerDuration = widget.timerDuration;
  AudioController get audio => widget.audio;
  RestTimer get timer => widget.timer;
  String? get backgroundAsset => widget.backgroundAsset;
  String? get musicSourceId => widget.musicSourceId;
  String? get natureSourceId => widget.natureSourceId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _run(audio.pauseForInterruption());
    } else if (state == AppLifecycleState.resumed) {
      _run(timer.check());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _run(audio.stopRest());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          if (backgroundAsset case final asset?)
            Positioned.fill(child: Image.asset(asset, fit: BoxFit.cover)),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Material(
                      color: AppColors.surface,
                      shape: const CircleBorder(),
                      child: BackButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.only(left: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.ink,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '나만의 방',
                              style: TextStyle(
                                color: AppColors.surface,
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '천천히 쉬어가세요',
                              style: TextStyle(color: AppColors.line),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: constraints.maxHeight * 0.55,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.all(Radius.circular(36)),
              ),
              child: SafeArea(
                top: false,
                child: ListenableBuilder(
                  listenable: Listenable.merge([audio, timer]),
                  builder: (context, _) => SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '휴식 공간',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const Text('음악을 고르고 편안한 시간을 보내세요.'),
                          const SizedBox(height: 20),
                          _channel('음악', AudioChannel.music, musicSourceId),
                          _channel('자연음', AudioChannel.nature, natureSourceId),
                          Material(
                            color: Colors.transparent,
                            child: SwitchListTile(
                              title: const Text('전체 음소거'),
                              value: audio.stateOf(AudioChannel.music).muted,
                              onChanged: (value) => _run(audio.setMuted(value)),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text('휴식 타이머'),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final minutes in _timerChoices)
                                ChoiceChip(
                                  label: Text('$minutes분'),
                                  selected:
                                      _selectedTimerDuration.inMinutes ==
                                      minutes,
                                  onSelected:
                                      timer.endsAt != null || timer.isPaused
                                      ? null
                                      : (_) => setState(() {
                                          _selectedTimerDuration = Duration(
                                            minutes: minutes,
                                          );
                                        }),
                                ),
                            ],
                          ),
                          Text(
                            timer.isPaused
                                ? '타이머 일시정지: ${(timer.remaining.inSeconds + 59) ~/ 60}분 남음'
                                : timer.endsAt != null
                                ? '종료 예정: ${TimeOfDay.fromDateTime(timer.endsAt!.toLocal()).format(context)}'
                                : timer.completed
                                ? '휴식 타이머가 종료됐어요.'
                                : '휴식 타이머가 꺼져 있어요.',
                          ),
                          AppButton(
                            label: timer.isPaused
                                ? '타이머 재개'
                                : timer.endsAt == null
                                ? '타이머 시작'
                                : '타이머 일시정지',
                            onPressed: () {
                              if (timer.isPaused) {
                                timer.resume();
                              } else if (timer.endsAt == null) {
                                timer.start(_selectedTimerDuration);
                              } else {
                                timer.pause();
                              }
                              audio.setEndsAt(timer.endsAt);
                            },
                          ),
                          if (timer.endsAt != null || timer.isPaused)
                            TextButton(
                              onPressed: () {
                                timer.cancel();
                                audio.setEndsAt(null);
                              },
                              child: const Text('타이머 취소'),
                            ),
                          if (timer.errorCode != null)
                            const Text('타이머 종료 후 오디오를 멈추지 못했어요.'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _channel(String label, AudioChannel channel, String? sourceId) {
    final state = audio.stateOf(channel);
    final isMusic = channel == AudioChannel.music;
    final playing = state.phase == AudioPhase.playing;
    final status = sourceId == null
        ? '꺼짐'
        : playing
        ? '재생 중'
        : state.phase == AudioPhase.paused
        ? '일시정지'
        : '재생 대기';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const Spacer(),
            if (!isMusic)
              Text(status, style: const TextStyle(color: AppColors.walnut)),
          ],
        ),
        if (sourceId == null)
          Text(isMusic ? '아직 선택한 LP가 없어요.' : '사용 가능한 자연음이 아직 없어요.'),
        if (isMusic)
          // 시안(F01)의 LP 카드: 디스크, 상태, 상태에 따른 재생 표시.
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFE6D8),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                _LpDisc(
                  discAsset: _lpDisc,
                  labelAsset: _lpLabel,
                  playing: sourceId != null && playing,
                  reducedMotion:
                      MediaQuery.disableAnimationsOf(context) ||
                      MediaQuery.accessibleNavigationOf(context),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sourceId == null ? 'LP 없음' : '휴식 음악',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        status,
                        style: const TextStyle(color: AppColors.walnut),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        _channelButton(
          label: playing ? '$label 일시정지' : '$label 재생',
          icon: playing
              ? Icons.pause_rounded
              : isMusic
              ? Icons.music_note_rounded
              : Icons.play_arrow_rounded,
          primary: isMusic,
          onPressed: sourceId == null
              ? null
              : () {
                  if (isMusic && state.phase == AudioPhase.idle) {
                    SfxScope.of(context).play(SfxId.lpStart);
                  }
                  _run(
                    playing
                        ? audio.pause(channel)
                        : state.phase == AudioPhase.paused
                        ? audio.resume(channel)
                        : audio.play(channel, sourceId),
                  );
                },
        ),
        if (playing || state.phase == AudioPhase.paused)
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

  /// 시안(F01)처럼 음악은 살구색, 자연음은 밝은 면에 테두리로 그린다.
  Widget _channelButton({
    required String label,
    required IconData icon,
    required bool primary,
    required VoidCallback? onPressed,
  }) => SizedBox(
    width: double.infinity,
    height: 56,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: primary ? AppColors.apricot : AppColors.surface,
        foregroundColor: AppColors.ink,
        disabledBackgroundColor: AppColors.line.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: primary
              ? BorderSide.none
              : const BorderSide(color: AppColors.line),
        ),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ExcludeSemantics(child: Icon(icon)),
            ),
          ),
          Text(label),
        ],
      ),
    ),
  );

  void _run(Future<void> action) {
    // AudioController exposes failures in AudioState for the visible retry UI.
    unawaited(action.catchError((Object _) {}));
  }
}

class _LpDisc extends StatefulWidget {
  const _LpDisc({
    required this.discAsset,
    required this.labelAsset,
    required this.playing,
    required this.reducedMotion,
  });

  final String discAsset;
  final String labelAsset;
  final bool playing;
  final bool reducedMotion;

  @override
  State<_LpDisc> createState() => _LpDiscState();
}

class _LpDiscState extends State<_LpDisc> with SingleTickerProviderStateMixin {
  late final AnimationController _rotation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_LpDisc oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.playing && !widget.reducedMotion) {
      if (!_rotation.isAnimating) _rotation.repeat();
    } else {
      _rotation.stop();
      if (!widget.playing) _rotation.value = 0;
    }
  }

  @override
  void dispose() {
    _rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.playing ? 'LP 재생 중' : 'LP 재생 대기',
    child: RotationTransition(
      key: const Key('lp_rotation'),
      turns: _rotation,
      child: SizedBox.square(
        dimension: 96,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(
              widget.discAsset,
              key: const Key('lp_disc'),
              width: 96,
              height: 96,
            ),
            Image.asset(
              widget.labelAsset,
              key: const Key('lp_label'),
              width: 32,
              height: 32,
            ),
          ],
        ),
      ),
    ),
  );
}
