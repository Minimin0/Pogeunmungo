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
  const _Note(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.walnut),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(color: AppColors.walnut)),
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
      TogetherReaction.hearts => '양털 하트 ${vm.hearts}개를 받았어요',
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

/// G02: 방에 모인 방문객. 스프라이트 5색을 겹쳐 놓은 군중이며 하트·끄덕임이 올라온다.
class _Crowd extends StatelessWidget {
  const _Crowd({required this.vm});

  final TogetherViewModel vm;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final height = size.height * 0.15;
    final assets = AppAssets.crowdVisitors;
    final cells = <Widget>[];
    // 3줄 x 5열. 뒷줄을 먼저 그려 앞줄이 위에 오게 한다.
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 5; col++) {
        final index = row * 5 + col;
        final me = row == 1 && col == 2;
        cells.add(
          Positioned(
            left: size.width * (0.02 + col * 0.18 + (row.isOdd ? 0.04 : 0)),
            top: size.height * (0.52 + row * 0.09),
            child: Column(
              children: [
                if (me)
                  Container(
                    key: const Key('together_me_tag'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _panelColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '나 ${vm.nickname}',
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                _Bob(
                  nodding:
                      vm.reaction == TogetherReaction.nods &&
                      (vm.nodding || index.isEven),
                  child: Image.asset(
                    assets[index % assets.length],
                    height: height,
                    errorBuilder: (_, _, _) =>
                        Icon(Icons.person, size: height * 0.6),
                  ),
                ),
                if (vm.reaction == TogetherReaction.hearts && index.isEven)
                  const Icon(
                    Icons.favorite,
                    size: 14,
                    color: Color(0xFFFF8FA3),
                  ),
              ],
            ),
          ),
        );
      }
    }
    return ExcludeSemantics(child: Stack(children: cells));
  }
}

/// 끄덕임: 살짝 아래로 내려갔다 올라온다. 사용자 모션 줄이기 설정이면 움직이지 않는다.
class _Bob extends StatelessWidget {
  const _Bob({required this.nodding, required this.child});

  final bool nodding;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSlide(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200),
    offset: nodding ? const Offset(0, 0.06) : Offset.zero,
    child: child,
  );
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
