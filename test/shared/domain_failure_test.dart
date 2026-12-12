import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/shared/messages/messages_ko.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';

void main() {
  group('DomainErrorCode', () {
    test('lists exactly the ten codes of the domain contract', () {
      expect(DomainErrorCode.values.map((c) => c.name), [
        'invalidInput',
        'unauthenticated',
        'forbidden',
        'consentRequired',
        'catalogMismatch',
        'conflict',
        'networkUnavailable',
        'storageFailure',
        'audioFailure',
        'unknown',
      ]);
    });
  });

  group('DomainFailure.of', () {
    test('derives the message key from the code', () {
      final failure = DomainFailure.of(DomainErrorCode.conflict);

      expect(failure.code, DomainErrorCode.conflict);
      expect(failure.messageKey, 'error.conflict');
    });

    test('marks transient failures as retryable', () {
      for (final code in [
        DomainErrorCode.networkUnavailable,
        DomainErrorCode.storageFailure,
        DomainErrorCode.catalogMismatch,
        DomainErrorCode.audioFailure,
      ]) {
        expect(DomainFailure.of(code).retryable, isTrue, reason: code.name);
      }
    });

    test('marks caller or policy failures as not retryable', () {
      for (final code in [
        DomainErrorCode.invalidInput,
        DomainErrorCode.unauthenticated,
        DomainErrorCode.forbidden,
        DomainErrorCode.consentRequired,
        DomainErrorCode.conflict,
        DomainErrorCode.unknown,
      ]) {
        expect(DomainFailure.of(code).retryable, isFalse, reason: code.name);
      }
    });

    test('allows overriding retryable and messageKey', () {
      final failure = DomainFailure.of(
        DomainErrorCode.invalidInput,
        retryable: true,
        messageKey: MessageKeys.bookNotFound,
      );

      expect(failure.retryable, isTrue);
      expect(failure.messageKey, MessageKeys.bookNotFound);
    });

    test('is a value object', () {
      final a = DomainFailure.of(DomainErrorCode.forbidden);
      final b = DomainFailure.of(DomainErrorCode.forbidden);
      final c = DomainFailure.of(DomainErrorCode.unknown);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });

    test('toString contains only code, retryable and message key', () {
      final failure = DomainFailure.of(DomainErrorCode.conflict);

      expect(
        failure.toString(),
        'DomainFailure(code: conflict, retryable: false, '
        'messageKey: error.conflict)',
      );
    });
  });

  group('messages', () {
    test('every default message key has a Korean message', () {
      for (final code in DomainErrorCode.values) {
        final key = DomainFailure.of(code).messageKey;
        expect(messagesKo.containsKey(key), isTrue, reason: key);
        expect(messageFor(key).trim(), isNotEmpty, reason: key);
      }
    });

    test('the book-not-found key has a message', () {
      expect(messageFor(MessageKeys.bookNotFound).trim(), isNotEmpty);
    });

    test('an unknown key falls back to the generic error message', () {
      expect(messageFor('does.not.exist'), messagesKo['error.unknown']);
    });
  });
}
