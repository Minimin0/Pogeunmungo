import 'package:pogeunmungo/shared/audio/sfx_id.dart';
import 'package:pogeunmungo/shared/audio/sfx_player.dart';

/// 호출된 효과음을 기록하는 테스트 전용 [SfxPlayer].
class RecordingSfxPlayer implements SfxPlayer {
  final List<SfxId> played = [];

  @override
  void play(SfxId id) => played.add(id);
}
