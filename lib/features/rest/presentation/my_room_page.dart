import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/assets/app_assets.dart';
import '../../../shared/audio/sfx_id.dart';
import '../../../shared/audio/sfx_scope.dart';
import '../../audio/domain/audio_controller.dart';
import '../domain/lp_catalog.dart';
import 'my_room_view_model.dart';
import 'my_room_timer_control.dart';

/// 나만의 방(유저플로우 F01~F07, L03): 큰 창 풍경 앞에서 LP와 자연 소리를 따로 켜고
/// 끄고 볼륨을 조절한다. 대화·추천 없이 들어올 수 있다.
///
/// 소리는 앱이 공유하는 [AudioController]가 맡는다. 화면이 닫히면 음악과 자연음을 멈춘다.
/// 백그라운드 재생은 P1 범위다.
class MyRoomPage extends StatefulWidget {
  const MyRoomPage({required this.audio, super.key});

  final AudioController audio;

  @override
  State<MyRoomPage> createState() => _MyRoomPageState();
}

class _MyRoomPageState extends State<MyRoomPage> with WidgetsBindingObserver {
  late final MyRoomViewModel _vm = MyRoomViewModel(audio: widget.audio);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      unawaited(widget.audio.pauseForInterruption().catchError((Object _) {}));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _vm.dispose();
    unawaited(widget.audio.stopRest().catchError((Object _) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.ink,
    body: ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: Image.asset(
              _vm.view == RoomView.valley
                  ? AppAssets.myRoomValley
                  : AppAssets.myRoomMountain,
              key: ValueKey(_vm.view),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.ink),
            ),
          ),
          _Character(compact: _vm.panel != RoomPanel.none),
          SafeArea(
            child: Column(
              children: [
                _TopBar(vm: _vm),
                Align(
                  alignment: Alignment.centerRight,
                  child: MyRoomTimerControl(audio: widget.audio),
                ),
                const Spacer(),
                _Bottom(vm: _vm),
              ],
            ),
          ),
          if (_vm.hasError) _ErrorDialog(vm: _vm),
        ],
      ),
    ),
  );
}

const _panelColor = Color(0xF2573727);
const _panelTextSoft = Color(0xFFE9D8C2);

class _Character extends StatelessWidget {
  const _Character({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment(0, compact ? 0.05 : 0.22),
    child: ExcludeSemantics(
      child: Image.asset(
        AppAssets.visitorIdleUp,
        height: MediaQuery.sizeOf(context).height * 0.2,
      ),
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.vm});

  final MyRoomViewModel vm;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
    child: Row(
      children: [
        Material(
          color: AppColors.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(18),
          child: SizedBox.square(
            dimension: 44,
            child: BackButton(
              key: const Key('my_room_back'),
              color: AppColors.ink,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _panelColor,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 14,
                  backgroundColor: Color(0x33FFFFFF),
                  child: Icon(Icons.headphones, size: 16, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: const Text(
                          '나만의 방',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const Text(
                        '혼자 듣는 조용한 방',
                        style: TextStyle(color: _panelTextSoft, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _ViewToggle(vm: vm),
      ],
    ),
  );
}

/// 창 풍경 토글. F01=계곡 보기, F07=산 보기.
class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.vm});

  final MyRoomViewModel vm;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: _panelColor,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      children: [
        _segment(
          const Key('my_room_view_mountain'),
          '산',
          Icons.landscape_outlined,
          RoomView.mountain,
        ),
        _segment(
          const Key('my_room_view_valley'),
          '계곡',
          Icons.water_outlined,
          RoomView.valley,
        ),
      ],
    ),
  );

  Widget _segment(Key key, String label, IconData icon, RoomView value) {
    final selected = vm.view == value;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label 보기',
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: () => vm.setView(value),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          alignment: Alignment.center,
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? AppColors.ink : _panelTextSoft,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.ink : _panelTextSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bottom extends StatelessWidget {
  const _Bottom({required this.vm});

  final MyRoomViewModel vm;

  @override
  Widget build(BuildContext context) {
    final Widget main;
    var showChips = true;
    switch (vm.panel) {
      case RoomPanel.lpList:
        main = _LpListPanel(vm: vm);
        showChips = false;
      case RoomPanel.nature:
        main = _NaturePanel(vm: vm);
        showChips = false;
      case RoomPanel.volume:
        main = _VolumePanel(vm: vm);
        showChips = false;
      case RoomPanel.none:
        main = vm.currentLp == null ? _LpBar(vm: vm) : _NowPlayingPanel(vm: vm);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          main,
          if (showChips) ...[const SizedBox(height: 8), _NatureChips(vm: vm)],
        ],
      ),
    );
  }
}

class _Disc extends StatelessWidget {
  const _Disc({this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Image.asset(
      'assets/images/ui/lp_player/lp_disc_base_3x.png',
      width: size,
      height: size,
      errorBuilder: (_, _, _) => Icon(Icons.album, size: size),
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = 16});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: _panelColor,
      borderRadius: BorderRadius.circular(28),
    ),
    child: child,
  );
}

/// F01: 아직 LP를 고르지 않았을 때의 LP 바.
class _LpBar extends StatelessWidget {
  const _LpBar({required this.vm});

  final MyRoomViewModel vm;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'LP를 골라 보세요',
    child: GestureDetector(
      key: const Key('my_room_lp_bar'),
      behavior: HitTestBehavior.opaque,
      onTap: vm.openLpList,
      child: _Panel(
        padding: 12,
        child: ExcludeSemantics(
          child: Row(
            children: [
              const _Disc(),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '나만의 방에서 천천히 쉬어 가요',
                      style: TextStyle(color: _panelTextSoft, fontSize: 11),
                    ),
                    Text(
                      'LP를 골라 보세요',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// F04: LP를 틀고 있는 동안의 재생·일시정지 패널.
class _NowPlayingPanel extends StatelessWidget {
  const _NowPlayingPanel({required this.vm});

  final MyRoomViewModel vm;

  @override
  Widget build(BuildContext context) {
    final lp = vm.currentLp!;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const _Disc(size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '지금 듣고 있는 LP',
                      style: TextStyle(color: _panelTextSoft, fontSize: 11),
                    ),
                    Text(
                      lp.title,
                      key: const Key('my_room_now_title'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      lp.artist,
                      style: const TextStyle(
                        color: _panelTextSoft,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: vm.musicPlaying ? '일시정지' : '재생',
                child: GestureDetector(
                  key: const Key('my_room_toggle_play'),
                  onTap: vm.togglePause,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: ExcludeSemantics(
                      child: Icon(
                        vm.musicPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            vm.musicPlaying ? '혼자 천천히 들어요' : '잠시 멈췄어요',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _panelTextSoft, fontSize: 12),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('my_room_choose_lp'),
            style: TextButton.styleFrom(
              backgroundColor: const Color(0x33FFFFFF),
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
            ),
            onPressed: vm.openLpList,
            child: const Text('LP 선택하기'),
          ),
        ],
      ),
    );
  }
}

/// F02·F03: LP 목록과 선택 완료.
class _LpListPanel extends StatelessWidget {
  const _LpListPanel({required this.vm});

  final MyRoomViewModel vm;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.62;
    return _Panel(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: const Text(
                      'LP 선택하기',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('my_room_panel_close'),
                  tooltip: '닫기',
                  color: Colors.white,
                  onPressed: vm.closePanel,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [for (final lp in lpCatalog) _lpRow(lp)],
              ),
            ),
            if (vm.selectedLp != null) ...[
              const SizedBox(height: 8),
              _OrangeButton(
                key: const Key('my_room_play_lp'),
                label: '이 LP 틀기',
                onPressed: () {
                  SfxScope.of(context).play(SfxId.lpStart);
                  vm.playSelected();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _lpRow(Lp lp) {
    final selected = vm.selectedLp?.id == lp.id;
    return Semantics(
      button: true,
      selected: selected,
      label: '${lp.title}, ${lp.artist}',
      child: GestureDetector(
        key: Key('my_room_lp_${lp.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => vm.selectLp(lp),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.apricot : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: ExcludeSemantics(
            child: Row(
              children: [
                const _Disc(size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lp.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '${lp.artist} · 예시 곡명',
                        style: const TextStyle(
                          color: _panelTextSoft,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.play_arrow_outlined, color: _panelTextSoft),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrangeButton extends StatelessWidget {
  const _OrangeButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.apricot,
        foregroundColor: AppColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      child: Text(label),
    ),
  );
}

IconData _natureIcon(String id) => switch (id) {
  'bird' => Icons.flutter_dash,
  'wind' => Icons.air,
  'stream' => Icons.waves,
  _ => Icons.water_drop_outlined,
};

/// F01·F04 아래의 자연 소리 칩. 누르면 소리를 켜고 F05 패널이 열린다.
class _NatureChips extends StatelessWidget {
  const _NatureChips({required this.vm});

  final MyRoomViewModel vm;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final sound in natureSounds)
        Expanded(
          child: _NatureChip(vm: vm, sound: sound),
        ),
    ],
  );
}

class _NatureChip extends StatelessWidget {
  const _NatureChip({required this.vm, required this.sound});

  final MyRoomViewModel vm;
  final NatureSound sound;

  @override
  Widget build(BuildContext context) {
    final selected = vm.currentNature == sound;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Semantics(
        button: true,
        selected: selected,
        label: sound.label,
        child: GestureDetector(
          key: Key('my_room_nature_${sound.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => vm.toggleNature(sound),
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: selected ? AppColors.surface : _panelColor,
              borderRadius: BorderRadius.circular(22),
            ),
            alignment: Alignment.center,
            child: ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _natureIcon(sound.id),
                      size: 16,
                      color: selected ? AppColors.ink : _panelTextSoft,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      sound.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: selected ? AppColors.ink : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// F05: 자연 소리 선택과 자연 소리 볼륨.
class _NaturePanel extends StatelessWidget {
  const _NaturePanel({required this.vm});

  final MyRoomViewModel vm;

  @override
  Widget build(BuildContext context) => _Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: const Text(
            '자연 소리',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
        ),
        const Text(
          '음악과 따로 켜고 끌 수 있어요',
          style: TextStyle(color: _panelTextSoft, fontSize: 12),
        ),
        const SizedBox(height: 12),
        _NatureChips(vm: vm),
        const SizedBox(height: 12),
        _VolumeRow(
          label: '자연 소리',
          value: vm.natureState.volume,
          onChanged: vm.setNatureVolume,
          sliderKey: const Key('my_room_nature_volume'),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            TextButton(
              key: const Key('my_room_open_volume'),
              style: TextButton.styleFrom(foregroundColor: _panelTextSoft),
              onPressed: vm.openVolume,
              child: const Text('개별 볼륨'),
            ),
          ],
        ),
        _OrangeButton(
          key: const Key('my_room_panel_done'),
          label: '완료',
          onPressed: vm.closePanel,
        ),
      ],
    ),
  );
}

/// F06: 음악·자연 소리 볼륨과 모두 음소거.
class _VolumePanel extends StatelessWidget {
  const _VolumePanel({required this.vm});

  final MyRoomViewModel vm;

  @override
  Widget build(BuildContext context) => _Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: const Text(
            '개별 볼륨',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _VolumeRow(
          label: '음악',
          value: vm.musicState.volume,
          onChanged: vm.setMusicVolume,
          sliderKey: const Key('my_room_music_volume'),
        ),
        _VolumeRow(
          label: '자연 소리',
          value: vm.natureState.volume,
          onChanged: vm.setNatureVolume,
          sliderKey: const Key('my_room_nature_volume'),
        ),
        Row(
          children: [
            const Expanded(
              child: Text(
                '모두 음소거',
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
            Switch(
              key: const Key('my_room_mute'),
              value: vm.muted,
              onChanged: vm.setMuted,
            ),
          ],
        ),
        const SizedBox(height: 8),
        _OrangeButton(
          key: const Key('my_room_panel_done'),
          label: '완료',
          onPressed: vm.closePanel,
        ),
      ],
    ),
  );
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.sliderKey,
  });

  final String label;
  final double value;
  final Future<void> Function(double) onChanged;
  final Key sliderKey;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
          Text(
            '${(value * 100).round()}',
            style: const TextStyle(color: _panelTextSoft, fontSize: 13),
          ),
        ],
      ),
      Slider(
        key: sliderKey,
        value: value.clamp(0, 1),
        activeColor: AppColors.apricot,
        inactiveColor: const Color(0x55FFFFFF),
        onChanged: (v) => unawaited(onChanged(v)),
        semanticFormatterCallback: (v) => '$label 음량 ${(v * 100).round()}퍼센트',
      ),
    ],
  );
}

/// L03: 재생에 실패했을 때.
class _ErrorDialog extends StatelessWidget {
  const _ErrorDialog({required this.vm});

  final MyRoomViewModel vm;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ModalBarrier(color: Color(0x99000000), dismissible: false),
      Center(
        child: Semantics(
          liveRegion: true,
          child: Container(
            key: const Key('my_room_error'),
            margin: const EdgeInsets.symmetric(horizontal: 28),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: Color(0xFFFBEBD6),
                    child: Icon(Icons.music_note, color: AppColors.apricot),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '소리를 재생하지 못했어요',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '잠시 후 다시 시도하거나 다른 LP를 골라 보세요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.walnut, fontSize: 13),
                ),
                const SizedBox(height: 16),
                _OrangeButton(
                  key: const Key('my_room_error_retry'),
                  label: '다시 시도',
                  onPressed: vm.retry,
                ),
                const SizedBox(height: 8),
                TextButton(
                  key: const Key('my_room_error_other'),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFEFE6D8),
                    foregroundColor: AppColors.ink,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: vm.chooseAnother,
                  child: const Text('다른 LP 고르기'),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
