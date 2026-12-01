/// 도메인 계약의 공통 오류 코드. 토큰·원문·서버 예외 문자열을 담지 않는다.
enum DomainErrorCode {
  invalidInput,
  unauthenticated,
  forbidden,
  consentRequired,
  catalogMismatch,
  conflict,
  networkUnavailable,
  storageFailure,
  audioFailure,
  unknown,
}

/// Repository가 실패를 반환할 때 쓰는 값. 메시지는 [messageKey]로만 전달한다.
class DomainFailure {
  const DomainFailure({
    required this.code,
    required this.retryable,
    required this.messageKey,
  });

  /// 코드별 기본 [retryable]과 `error.<code>` 메시지 키를 채운다.
  factory DomainFailure.of(
    DomainErrorCode code, {
    bool? retryable,
    String? messageKey,
  }) => DomainFailure(
    code: code,
    retryable: retryable ?? _defaultRetryable(code),
    messageKey: messageKey ?? 'error.${code.name}',
  );

  final DomainErrorCode code;
  final bool retryable;
  final String messageKey;

  static bool _defaultRetryable(DomainErrorCode code) => switch (code) {
    DomainErrorCode.networkUnavailable ||
    DomainErrorCode.storageFailure ||
    DomainErrorCode.catalogMismatch ||
    DomainErrorCode.audioFailure => true,
    DomainErrorCode.invalidInput ||
    DomainErrorCode.unauthenticated ||
    DomainErrorCode.forbidden ||
    DomainErrorCode.consentRequired ||
    DomainErrorCode.conflict ||
    DomainErrorCode.unknown => false,
  };

  @override
  bool operator ==(Object other) =>
      other is DomainFailure &&
      other.code == code &&
      other.retryable == retryable &&
      other.messageKey == messageKey;

  @override
  int get hashCode => Object.hash(code, retryable, messageKey);

  @override
  String toString() =>
      'DomainFailure(code: ${code.name}, retryable: $retryable, '
      'messageKey: $messageKey)';
}
