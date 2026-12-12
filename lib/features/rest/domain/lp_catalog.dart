/// 나만의 방(F01~F07)에서 고르는 LP와 자연 소리. 음원은 모두 자체 합성한 임시 음원이며
/// 같은 파일명으로 교체해도 된다(`tool/generate_scene_audio.py`, AUDIO_LICENSES.md).
class Lp {
  const Lp({
    required this.id,
    required this.title,
    required this.artist,
    required this.asset,
  });

  final String id;
  final String title;

  /// 시안의 "포근 피아노 · 예시 곡명" 같은 표기. 실제 아티스트가 아니다.
  final String artist;
  final String asset;
}

class NatureSound {
  const NatureSound({
    required this.id,
    required this.label,
    required this.asset,
  });

  final String id;
  final String label;
  final String asset;
}

const lpCatalog = <Lp>[
  Lp(
    id: 'lp_01',
    title: '비 오는 밤의 찻잔',
    artist: '포근 피아노',
    asset: 'assets/audio/music/lp_01.wav',
  ),
  Lp(
    id: 'lp_02',
    title: '느린 오후의 창가',
    artist: '포근 기타',
    asset: 'assets/audio/music/lp_02.wav',
  ),
  Lp(
    id: 'lp_03',
    title: '새벽 세 시의 서점',
    artist: '포근 피아노',
    asset: 'assets/audio/music/lp_03.wav',
  ),
  Lp(
    id: 'lp_04',
    title: '숲길 산책',
    artist: '포근 현악',
    asset: 'assets/audio/music/lp_04.wav',
  ),
  Lp(
    id: 'lp_05',
    title: '따뜻한 담요',
    artist: '포근 피아노',
    asset: 'assets/audio/music/lp_05.wav',
  ),
  Lp(
    id: 'lp_06',
    title: '별이 내리는 밤',
    artist: '포근 신스',
    asset: 'assets/audio/music/lp_06.wav',
  ),
];

const natureSounds = <NatureSound>[
  NatureSound(
    id: 'bird',
    label: '새소리',
    asset: 'assets/audio/music/nature_bird.wav',
  ),
  NatureSound(
    id: 'wind',
    label: '바람',
    asset: 'assets/audio/music/nature_wind.wav',
  ),
  NatureSound(
    id: 'stream',
    label: '계곡물',
    asset: 'assets/audio/music/nature_stream.wav',
  ),
  NatureSound(
    id: 'rain',
    label: '빗소리',
    asset: 'assets/audio/music/rest_nature.wav',
  ),
];
