import 'dart:async';

import '../../../shared/audio/sfx_id.dart';
import '../../../shared/audio/sfx_player.dart';
import '../domain/audio_controller.dart';

class AudioSfxPlayer implements SfxPlayer {
  AudioSfxPlayer(this.audio);

  final AudioController audio;

  static const _assets = <SfxId, String>{
    SfxId.doorBell: 'assets/audio/sfx/door_bell.wav',
    SfxId.cardAppear: 'assets/audio/sfx/card_appear.wav',
    SfxId.bookPlace: 'assets/audio/sfx/card_appear.wav',
    SfxId.pageTurn: 'assets/audio/sfx/page_turn.wav',
    SfxId.footstep: 'assets/audio/sfx/footstep.wav',
    SfxId.shelveBook: 'assets/audio/sfx/shelve_book.wav',
    SfxId.lpStart: 'assets/audio/sfx/lp_start.wav',
    SfxId.doorClose: 'assets/audio/sfx/door_close.wav',
  };

  @override
  void play(SfxId id) {
    final asset = _assets[id];
    if (asset == null) return;
    try {
      unawaited(
        audio.play(AudioChannel.effects, asset).catchError((Object _) {}),
      );
    } catch (_) {}
  }
}
