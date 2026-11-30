/// 검색용 문자열 정규화.
///
/// 1. 풀어쓴 한글 자모(초성·중성·종성)를 조합형 음절로 합친다(NFD → NFC). macOS·
///    iOS 입력이나 붙여넣기에서 같은 글자가 다른 코드로 들어와도 일치시키기 위함이다.
/// 2. 라틴 문자를 소문자로 바꾼다.
/// 3. 모든 공백(탭·줄바꿈 포함)을 한 칸으로 줄이고 앞뒤를 자른다.
///
/// 한글 호환 자모(ㄱ, ㅏ 등)와 합칠 수 없는 낱자모는 그대로 둔다.
String normalizeSearchText(String input) {
  final composed = _composeHangul(input);
  return composed.toLowerCase().replaceAll(_whitespace, ' ').trim();
}

final _whitespace = RegExp(r'\s+');

const _leadingStart = 0x1100; // ᄀ
const _leadingEnd = 0x1112; // ᄒ
const _vowelStart = 0x1161; // ᅡ
const _vowelEnd = 0x1175; // ᅵ
const _trailingBase = 0x11A7; // 종성 인덱스 0(없음)에 해당하는 값
const _trailingEnd = 0x11C2; // ᇂ
const _syllableStart = 0xAC00; // 가
const _syllableEnd = 0xD7A3; // 힣
const _vowelCount = 21;
const _trailingCount = 28;

String _composeHangul(String text) {
  final runes = text.runes.toList();
  final out = StringBuffer();
  var i = 0;
  while (i < runes.length) {
    final c = runes[i];
    final hasNext = i + 1 < runes.length;
    if (hasNext && _isLeading(c) && _isVowel(runes[i + 1])) {
      var code =
          _syllableStart +
          ((c - _leadingStart) * _vowelCount + (runes[i + 1] - _vowelStart)) *
              _trailingCount;
      i += 2;
      if (i < runes.length && _isTrailing(runes[i])) {
        code += runes[i] - _trailingBase;
        i++;
      }
      out.writeCharCode(code);
    } else if (hasNext && _isOpenSyllable(c) && _isTrailing(runes[i + 1])) {
      out.writeCharCode(c + runes[i + 1] - _trailingBase);
      i += 2;
    } else {
      out.writeCharCode(c);
      i++;
    }
  }
  return out.toString();
}

bool _isLeading(int c) => c >= _leadingStart && c <= _leadingEnd;
bool _isVowel(int c) => c >= _vowelStart && c <= _vowelEnd;
bool _isTrailing(int c) => c > _trailingBase && c <= _trailingEnd;

/// 종성이 없는 조합형 음절(가, 하 등).
bool _isOpenSyllable(int c) =>
    c >= _syllableStart &&
    c <= _syllableEnd &&
    (c - _syllableStart) % _trailingCount == 0;
