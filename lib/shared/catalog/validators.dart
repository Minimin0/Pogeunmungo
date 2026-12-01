/// 카탈로그 데이터 검증 함수. JSON·DB와 같은 표현을 강제한다.
library;

final _uuidPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);
final _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
final _isbnSeparators = RegExp(r'[\s-]');
final _digits = RegExp(r'^\d+$');

/// 소문자·하이픈 포함 정규 UUID 문자열인지.
bool isCanonicalUuid(String value) => _uuidPattern.hasMatch(value);

/// 시간대 없는 `YYYY-MM-DD`이면서 실제 달력에 있는 날짜인지.
bool isValidIsoDate(String value) {
  final match = _datePattern.firstMatch(value);
  if (match == null) return false;
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final date = DateTime.utc(year, month, day);
  return date.year == year && date.month == month && date.day == day;
}

/// 하이픈·공백을 제거하고 체크섬이 맞는 ISBN-10/13만 대문자로 반환한다.
/// 유효하지 않으면 null.
String? normalizeIsbn(String value) {
  final cleaned = value.replaceAll(_isbnSeparators, '').toUpperCase();
  return switch (cleaned.length) {
    13 when _digits.hasMatch(cleaned) && _isbn13Valid(cleaned) => cleaned,
    10 when _isbn10Valid(cleaned) => cleaned,
    _ => null,
  };
}

bool _isbn13Valid(String digits) {
  var sum = 0;
  for (var i = 0; i < 13; i++) {
    sum += int.parse(digits[i]) * (i.isEven ? 1 : 3);
  }
  return sum % 10 == 0;
}

bool _isbn10Valid(String value) {
  var sum = 0;
  for (var i = 0; i < 10; i++) {
    final char = value[i];
    final int digit;
    if (i == 9 && char == 'X') {
      digit = 10;
    } else if (RegExp(r'^\d$').hasMatch(char)) {
      digit = int.parse(char);
    } else {
      return false;
    }
    sum += digit * (10 - i);
  }
  return sum % 11 == 0;
}
