import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/catalog/domain/search_text.dart';

// 조합형(NFC) '한글'과 자모로 풀어쓴(NFD) '한글'.
const _nfcHangul = '한글';
const _nfdHangul = '한글';

void main() {
  group('normalizeSearchText', () {
    test('composes decomposed Hangul jamo into syllables', () {
      expect(normalizeSearchText(_nfdHangul), _nfcHangul);
    });

    test('composes a leading and vowel jamo without a final consonant', () {
      expect(normalizeSearchText('가'), '가');
    });

    test('adds a final jamo to an already composed syllable without one', () {
      expect(normalizeSearchText('각'), '각');
    });

    test('leaves a syllable that already has a final consonant alone', () {
      expect(normalizeSearchText('각ᆨ'), '각ᆨ');
    });

    test('leaves jamo that cannot compose alone', () {
      expect(normalizeSearchText('ᄀ'), 'ᄀ');
      expect(normalizeSearchText('ᅡ'), 'ᅡ');
      expect(normalizeSearchText('ㄱ'), 'ㄱ');
    });

    test('keeps already composed text unchanged', () {
      expect(normalizeSearchText('포근한 서점'), '포근한 서점');
    });

    test('lowercases Latin letters and leaves Hangul alone', () {
      expect(normalizeSearchText('Hello 한글 ABC'), 'hello 한글 abc');
    });

    test('trims and collapses every kind of whitespace', () {
      expect(normalizeSearchText('  책 \t 한\n권   '), '책 한 권');
    });

    test('turns blank input into an empty string', () {
      expect(normalizeSearchText(''), '');
      expect(normalizeSearchText('  \t\n '), '');
    });

    test('composes inside mixed text', () {
      expect(normalizeSearchText('A $_nfdHangul B'), 'a 한글 b');
    });
  });
}
