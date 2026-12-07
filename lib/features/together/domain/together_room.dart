/// 함께 듣는 방(G01~G05)의 로컬 가짜 데이터.
///
/// 서버 동기화(참여 인원·하트 집계)는 P2라 아직 없다. 화면은 이 인터페이스만 보고,
/// 서버 연결 시 구현체만 바꾼다. 닉네임만 노출하며 대화는 존재하지 않는다.
class TogetherParticipant {
  const TogetherParticipant({required this.nickname, this.isMe = false});

  final String nickname;
  final bool isMe;
}

class TogetherTrack {
  const TogetherTrack({
    required this.title,
    required this.artist,
    required this.asset,
  });

  final String title;
  final String artist;
  final String asset;
}

abstract class TogetherRoomSource {
  TogetherTrack get track;

  /// 나를 포함한 참여자. 첫 항목이 나다.
  List<TogetherParticipant> participants(String myNickname);

  /// 지금까지 받은 양털 하트 수(내가 보낸 것 제외).
  int get heartsReceived;

  /// 나를 제외하고 지금 끄덕이는 사람 수.
  int get othersNodding;
}

class LocalTogetherRoomSource implements TogetherRoomSource {
  const LocalTogetherRoomSource();

  static const _names = [
    '포근한 책갈피',
    '조용한 달빛',
    '향긋한 등불',
    '다정한 구름',
    '따뜻한 찻잔',
    '차분한 새벽',
    '몽글한 별',
  ];

  @override
  TogetherTrack get track => const TogetherTrack(
    title: '비 오는 밤의 찻잔',
    artist: '포근 피아노',
    asset: 'assets/audio/music/lp_01.wav',
  );

  @override
  List<TogetherParticipant> participants(String myNickname) => [
    TogetherParticipant(nickname: myNickname, isMe: true),
    for (var i = 0; i < 23; i++)
      TogetherParticipant(
        nickname: i < _names.length ? _names[i] : '${_names[i % 7]} ${i ~/ 7}',
      ),
  ];

  @override
  int get heartsReceived => 11;

  @override
  int get othersNodding => 4;
}
