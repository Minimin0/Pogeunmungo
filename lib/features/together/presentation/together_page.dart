import 'dart:math' as math;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/assets/app_assets.dart';
import '../../audio/domain/audio_controller.dart';
import 'together_view_model.dart';

const _panelColor = Color(0xF2573727);
const _panelTextSoft = Color(0xFFE9D8C2);

/// 함께 듣는 방(유저플로우 G01~G05): 같은 음악을 함께 듣고 양털 하트와 끄덕임으로만
/// 마음을 전한다. 닉네임만 보이고 대화는 없으며 저장하는 것도 없다.
///
/// 지금은 로컬 가짜 데이터다(서버 동기화는 P2). 신고·차단은 명세에 없어 넣지 않았다.
class TogetherPage extends StatefulWidget {
  const TogetherPage({
    required this.audio,
    this.nickname = '느린 발걸음',
    super.key,
  });

  final AudioController audio;
  final String nickname;

  @override
  State<TogetherPage> createState() => _TogetherPageState();
}

class _TogetherPageState extends State<TogetherPage>
    with WidgetsBindingObserver {
  late final TogetherViewModel _vm = TogetherViewModel(
    audio: widget.audio,
    nickname: widget.nickname,
  );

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
              AppAssets.myRoomValley,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.ink),
            ),
          ),
          if (_vm.phase == TogetherPhase.room) ...[
            _Crowd(vm: _vm),
            SafeArea(
              child: Column(
                children: [
                  _TopBar(vm: _vm),
                  _NowPlaying(vm: _vm),
                  _ReactionBanner(vm: _vm),
                  const Spacer(),
                  _BottomBar(vm: _vm),
                ],
              ),
            ),
            if (_vm.rosterOpen) _RosterSheet(vm: _vm),
          ] else ...[
            SafeArea(child: _BackOnly()),
            _EntrySheet(vm: _vm),
          ],
        ],
      ),
    ),
  );
}

class _BackButtonChip extends StatelessWidget {
  const _BackButtonChip();

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface.withValues(alpha: 0.92),
    borderRadius: BorderRadius.circular(18),
    child: SizedBox.square(
      dimension: 44,
      child: BackButton(
        key: const Key('together_back'),
        color: AppColors.ink,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
    ),
  );
}

class _BackOnly extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Align(
    alignment: Alignment.topLeft,
    child: Padding(
      padding: EdgeInsets.fromLTRB(12, 8, 0, 0),
      child: _BackButtonChip(),
    ),
  );
}

/// G01: 입장 시트.
class _EntrySheet extends StatelessWidget {
  const _EntrySheet({required this.vm});

  final TogetherViewModel vm;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: Container(
      key: const Key('together_entry'),
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: const Text(
              '함께 듣는 방',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '같은 음악을 함께 들으며 조용히 쉬어 가요.\n이야기는 나누지 않고, 하트와 끄덕임으로만 마음을 전해요.',
            style: TextStyle(color: AppColors.walnut, height: 1.4),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final asset in AppAssets.crowdVisitors)
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Image.asset(
                    asset,
                    height: 38,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.person, size: 32),
                  ),
                ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${vm.participantCount}명이 함께 듣는 중',
                  style: const TextStyle(
                    color: AppColors.apricot,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _Note(Icons.person_outline, '닉네임만 보여요'),
          const _Note(Icons.lock_outline, '대화는 저장되지 않아요'),
          const _Note(
            Icons.info_outline,
            '시연용 화면이에요. 함께 듣는 사람들은 가상의 참여자예요',
            key: Key('together_demo_notice'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              key: const Key('together_enter'),
              onPressed: () => unawaited(vm.enter()),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.apricot,
                foregroundColor: AppColors.ink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('입장하기'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.walnut),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: const TextStyle(color: AppColors.walnut)),
        ),
      ],
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.vm});

  final TogetherViewModel vm;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
    child: Row(
      children: [
        const _BackButtonChip(),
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
                  child: Icon(Icons.groups_2, size: 16, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: const Text(
                          '함께 듣는 방',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Text(
                        '지금 ${vm.participantCount}명이 함께 듣고 있어요',
                        style: const TextStyle(
                          color: _panelTextSoft,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  key: const Key('together_demo_badge'),
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    '시연용',
                    style: TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: _panelColor,
          shape: const CircleBorder(),
          child: IconButton(
            key: const Key('together_sound'),
            tooltip: vm.soundOn ? '소리 끄기' : '소리 켜기',
            onPressed: () => unawaited(vm.toggleSound()),
            icon: Icon(
              vm.soundOn ? Icons.volume_up : Icons.volume_off,
              color: Colors.white,
            ),
          ),
        ),
      ],
    ),
  );
}

class _NowPlaying extends StatelessWidget {
  const _NowPlaying({required this.vm});

  final TogetherViewModel vm;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFF2A1A10),
            child: Icon(Icons.album, color: AppColors.apricot),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '함께 듣는 중',
                  style: TextStyle(color: _panelTextSoft, fontSize: 11),
                ),
                Text(
                  '${vm.track.title} · ${vm.track.artist}',
                  key: const Key('together_track'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.equalizer,
            color: vm.soundOn ? AppColors.apricot : _panelTextSoft,
          ),
        ],
      ),
    ),
  );
}

/// G04·G05: 반응 안내 배너.
class _ReactionBanner extends StatelessWidget {
  const _ReactionBanner({required this.vm});

  final TogetherViewModel vm;

  @override
  Widget build(BuildContext context) {
    final text = switch (vm.reaction) {
      TogetherReaction.hearts => '양털 하트 ${vm.heartTaps}개를 눌렀어요',
      TogetherReaction.nods => '${vm.noddingCount}명이 끄덕이고 있어요',
      TogetherReaction.none => null,
    };
    if (text == null) return const SizedBox(height: 40);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        liveRegion: true,
        child: Container(
          key: const Key('together_reaction'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: _panelColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                vm.reaction == TogetherReaction.hearts
                    ? Icons.favorite
                    : Icons.sentiment_satisfied_alt,
                size: 16,
                color: vm.reaction == TogetherReaction.hearts
                    ? const Color(0xFFFF8FA3)
                    : Colors.white,
              ),
              const SizedBox(width: 6),
              Text(
                text,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// G02: 방에 모인 방문객. 모두 창을 향해 서 있는 뒷모습이며 서로 겹치지 않게 줄을
/// 맞춰 선다. 하트와 끄덕임은 내 캐릭터에서만 일어난다.
class _Crowd extends StatelessWidget {
  const _Crowd({required this.vm});

  final TogetherViewModel vm;

  static const _rows = 5;
  static const _cols = 5;
  static const _count = 24;
  // 뒤줄은 작게, 앞줄은 크게 그려 유저플로우처럼 원근감이 생긴다.
  static const _scales = [0.74, 0.82, 0.91, 1.0, 1.1];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // 군중은 러그 위(화면 아래쪽)에 모이고 하단 바 위까지 내려온다.
    final top = size.height * 0.53;
    final bottom = size.height - 150 - MediaQuery.paddingOf(context).bottom;
    final area = bottom - top;
    final colWidth = size.width / (_cols + 0.5);
    // 가장 큰 앞줄도 같은 줄의 이웃과 닿지 않도록 칸 너비로 높이를 제한한다.
    final baseH = math.min(area * 0.4, colWidth * 0.95 * 1.5 / _scales.last);
    final lastH = baseH * _scales.last;
    final step = (area - lastH) / (_rows - 1);
    final assets = AppAssets.crowdVisitorsBack;
    final cells = <Widget>[];
    Widget? meCell;
    for (var row = 0; row < _rows; row++) {
      final charHeight = baseH * _scales[row];
      final charWidth = charHeight * 2 / 3;
      for (var col = 0; col < _cols; col++) {
        final index = row * _cols + col;
        // 24명을 5×5 칸에 채우되, 맨 뒷줄 왼쪽(축음기 앞) 한 칸은 비운다.
        if (index < _rows * _cols - _count) continue;
        final me = row == 3 && col == 2;
        final image = Image.asset(
          assets[index % assets.length],
          height: charHeight,
          errorBuilder: (_, _, _) => Icon(Icons.person, size: charHeight * 0.6),
        );
        final cell = Positioned(
          left:
              colWidth * (col + 0.25) +
              (colWidth - charWidth) / 2 +
              (row.isOdd ? colWidth * 0.5 : 0) -
              colWidth * 0.25,
          top: top + row * step,
          child: me
              ? _Me(vm: vm, width: charWidth, height: charHeight, child: image)
              : image,
        );
        if (me) {
          meCell = cell;
        } else {
          cells.add(cell);
        }
      }
    }
    if (meCell != null) cells.add(meCell);
    return ExcludeSemantics(child: Stack(children: cells));
  }
}

/// 내 캐릭터: 몸에 붙은 이름표, 누를 때마다 머리 위로 뜨는 하트, 끄덕임 표시.
class _Me extends StatefulWidget {
  const _Me({
    required this.vm,
    required this.width,
    required this.height,
    required this.child,
  });

  final TogetherViewModel vm;
  final double width;
  final double height;
  final Widget child;

  @override
  State<_Me> createState() => _MeState();
}

class _MeState extends State<_Me> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _sync(bool active) {
    if (active && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!active && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final vm = widget.vm;
    _sync(vm.nodding && !reduceMotion);
    final taps = vm.heartTaps;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned.fill(
            key: const Key('together_me_character'),
            child: widget.child,
          ),
          // 끄덕임: 캐릭터는 가만히 있고 머리 양옆에 작은 호가 깜빡인다.
          if (vm.nodding)
            Positioned.fill(
              child: AnimatedBuilder(
                key: const Key('together_nod_marks'),
                animation: _pulse,
                builder: (_, _) => CustomPaint(
                  painter: _NodMarksPainter(
                    opacity: reduceMotion ? 1 : 0.35 + 0.65 * _pulse.value,
                  ),
                ),
              ),
            ),
          // 이름표는 몸 위에 얹는다. 다른 캐릭터와 겹치지 않는다.
          Positioned(
            top: widget.height * 0.55,
            child: Container(
              key: const Key('together_me_tag'),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _panelColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '나 ${vm.nickname}',
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
          ),
          // 최근 하트 몇 개만 그린다. 누를 때마다 새 하트가 머리 위에서 올라가며 사라진다.
          for (var id = taps > 5 ? taps - 4 : 1; id <= taps; id++)
            Positioned(
              top: -8,
              child: _FloatingHeart(
                key: Key('together_heart_$id'),
                sway: (id.isEven ? 1 : -1) * (6.0 + (id % 3) * 4),
                still: reduceMotion && id == taps,
                hidden: reduceMotion && id != taps,
              ),
            ),
        ],
      ),
    );
  }
}

/// 머리 양옆의 끄덕임 표시 `( )`.
class _NodMarksPainter extends CustomPainter {
  const _NodMarksPainter({required this.opacity});

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    final cy = size.height * 0.3;
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 2; i++) {
        final x = size.width / 2 + side * (size.width * (0.44 + i * 0.12));
        final r = size.height * (0.10 + i * 0.04);
        final rect = Rect.fromCenter(
          center: Offset(x, cy),
          width: r,
          height: r * 2,
        );
        // 바깥쪽으로 볼록한 호.
        canvas.drawArc(rect, side < 0 ? 2.44 : -0.7, 1.4, false, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_NodMarksPainter old) => old.opacity != opacity;
}

class _FloatingHeart extends StatelessWidget {
  const _FloatingHeart({
    required this.sway,
    required this.still,
    required this.hidden,
    super.key,
  });

  final double sway;
  final bool still;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    if (hidden) return const SizedBox.shrink();
    const heart = Icon(Icons.favorite, size: 26, color: Color(0xFFFF8FA3));
    if (still) return heart;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1800),
      curve: Curves.easeOut,
      builder: (_, t, child) => Opacity(
        opacity: (1 - t).clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(sway * t, -70 * t),
          child: child,
        ),
      ),
      child: heart,
    );
  }
}

/// G02: 하단 바(참여 인원 / 양털 하트 / 끄덕끄덕).
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.vm});

  final TogetherViewModel vm;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _panelColor,
        borderRadius: BorderRadius.circular(36),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _BarButton(
            key: const Key('together_roster_open'),
            icon: Icons.groups_2_outlined,
            label: '참여 인원',
            onPressed: vm.openRoster,
          ),
          SizedBox(
            width: 76,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  label: '양털 하트 보내기',
                  child: Material(
                    color: AppColors.apricot,
                    shape: const CircleBorder(),
                    child: InkWell(
                      key: const Key('together_heart'),
                      customBorder: const CircleBorder(),
                      onTap: vm.sendHeart,
                      child: const SizedBox.square(
                        dimension: 60,
                        child: Icon(
                          Icons.favorite,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                ),
                const Text(
                  '양털 하트',
                  style: TextStyle(color: AppColors.apricot, fontSize: 11),
                ),
              ],
            ),
          ),
          _BarButton(
            key: const Key('together_nod'),
            icon: vm.nodding
                ? Icons.sentiment_very_satisfied
                : Icons.sentiment_satisfied_alt,
            label: '끄덕끄덕',
            onPressed: vm.toggleNod,
            selected: vm.nodding,
          ),
        ],
      ),
    ),
  );
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 64, minHeight: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected ? AppColors.apricot : Colors.white,
              size: 26,
            ),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.apricot : _panelTextSoft,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// G03: 참여 인원 시트.
class _RosterSheet extends StatelessWidget {
  const _RosterSheet({required this.vm});

  final TogetherViewModel vm;

  @override
  Widget build(BuildContext context) {
    final people = vm.participants;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        key: const Key('together_roster'),
        height: MediaQuery.sizeOf(context).height * 0.55,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: const Text(
                            '함께 듣는 사람들',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${people.length}명이 함께 듣고 있어요',
                          style: const TextStyle(
                            color: AppColors.walnut,
                            fontSize: 12,
                          ),
                        ),
                        const Text(
                          '시연용 가상 참여자예요',
                          key: Key('together_roster_demo_notice'),
                          style: TextStyle(
                            color: AppColors.walnut,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('together_roster_close'),
                    tooltip: '닫기',
                    onPressed: vm.closeRoster,
                    icon: const Icon(Icons.close, color: AppColors.ink),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: people.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.line),
                itemBuilder: (_, i) {
                  final p = people[i];
                  return ListTile(
                    key: Key('together_person_$i'),
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.line,
                      backgroundImage: AssetImage(
                        AppAssets.crowdVisitors[i %
                            AppAssets.crowdVisitors.length],
                      ),
                    ),
                    title: Text(
                      p.nickname,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: p.isMe
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDDEBD5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text('나'),
                          )
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
