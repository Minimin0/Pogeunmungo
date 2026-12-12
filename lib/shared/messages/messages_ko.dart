/// [DomainFailure.messageKey]로 쓰는 상수 키.
///
/// 키는 언어 비의존 식별자이고 문구는 아래 [messagesKo]에만 둔다. 다국어가
/// 필요해지면 이 맵을 intl/ARB로 교체한다.
class MessageKeys {
  static const bookNotFound = 'catalog.bookNotFound';
}

/// 알 수 없는 키일 때 쓰는 키.
const _fallbackKey = 'error.unknown';

const Map<String, String> messagesKo = {
  'error.invalidInput': '입력한 내용을 확인해 주세요',
  'error.unauthenticated': '로그인이 필요해요',
  'error.forbidden': '이 작업을 할 수 없어요',
  'error.consentRequired': '먼저 동의가 필요해요',
  'error.catalogMismatch': '도서 목록이 오래되었어요. 잠시 후 다시 시도해 주세요',
  'error.conflict': '이미 처리된 항목이에요',
  'error.networkUnavailable': '네트워크 연결을 확인해 주세요',
  'error.storageFailure': '저장하지 못했어요. 다시 시도해 주세요',
  'error.audioFailure': '소리를 재생하지 못했어요',
  _fallbackKey: '문제가 발생했어요',
  MessageKeys.bookNotFound: '찾는 책이 없어요',
};

/// [key]의 한국어 문구. 등록되지 않은 키는 일반 오류 문구로 대체한다.
String messageFor(String key) => messagesKo[key] ?? messagesKo[_fallbackKey]!;
