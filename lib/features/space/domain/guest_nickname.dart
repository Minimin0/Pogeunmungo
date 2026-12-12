import 'dart:math';

/// 게스트 닉네임 최대 길이. 서버 프로필 닉네임 검증과 맞출 때 기준이 된다.
const guestNicknameMaxLength = 10;

/// 형용사 목록. 사서 이름(몽글)과 겹치지 않게 고른다.
const guestNicknameAdjectives = [
  '포근한',
  '느긋한',
  '따뜻한',
  '조용한',
  '다정한',
  '말랑한',
  '졸린',
  '반짝이는',
  '한적한',
  '향긋한',
];

const guestNicknameNouns = [
  '책갈피',
  '다람쥐',
  '찻잔',
  '구름',
  '고양이',
  '나무',
  '별빛',
  '등불',
  '오리',
  '토끼',
];

/// 비로그인 입장용 랜덤 닉네임을 만든다.
///
/// 결과는 메모리에서만 쓰며 서버 계정이나 프로필을 자동으로 만들지 않는다.
/// 테스트에서는 시드가 있는 [Random]을 주입해 결과를 고정한다.
class GuestNicknameGenerator {
  GuestNicknameGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// `"<형용사> <명사>"` 형태의 닉네임.
  String next() {
    final adjective =
        guestNicknameAdjectives[_random.nextInt(
          guestNicknameAdjectives.length,
        )];
    final noun = guestNicknameNouns[_random.nextInt(guestNicknameNouns.length)];
    return '$adjective $noun';
  }
}
