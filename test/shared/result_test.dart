import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/shared/result/domain_failure.dart';
import 'package:pogeunmungo/shared/result/result.dart';

void main() {
  const failure = DomainFailure(
    code: DomainErrorCode.conflict,
    retryable: false,
    messageKey: 'error.conflict',
  );

  group('Result', () {
    test('Success exposes its value and no failure', () {
      const Result<int> result = Success(7);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, 7);
      expect(result.failureOrNull, isNull);
    });

    test('Failure exposes its failure and no value', () {
      const Result<int> result = Failure(failure);

      expect(result.isSuccess, isFalse);
      expect(result.valueOrNull, isNull);
      expect(result.failureOrNull, same(failure));
    });

    test('when runs only the success branch for Success', () {
      const Result<int> result = Success(2);
      final calls = <String>[];

      final out = result.when(
        success: (value) {
          calls.add('success');
          return value * 10;
        },
        failure: (_) {
          calls.add('failure');
          return -1;
        },
      );

      expect(out, 20);
      expect(calls, ['success']);
    });

    test('when runs only the failure branch for Failure', () {
      const Result<int> result = Failure(failure);
      final calls = <String>[];

      final out = result.when(
        success: (_) {
          calls.add('success');
          return 0;
        },
        failure: (f) {
          calls.add('failure');
          return f.code.index;
        },
      );

      expect(out, DomainErrorCode.conflict.index);
      expect(calls, ['failure']);
    });

    test('a switch over the sealed type is exhaustive', () {
      String describe(Result<String> result) => switch (result) {
        Success(:final value) => 'ok:$value',
        Failure(:final failure) => 'err:${failure.code.name}',
      };

      expect(describe(const Success('a')), 'ok:a');
      expect(describe(const Failure(failure)), 'err:conflict');
    });

    test('Result<void> can represent a successful empty result', () {
      const Result<void> result = Success(null);

      expect(result.isSuccess, isTrue);
      expect(
        result.when(success: (_) => 'saved', failure: (_) => 'failed'),
        'saved',
      );
    });

    test('Success<void> and Failure<void> require branch-based handling', () {
      const Result<void> success = Success(null);
      const Result<void> failed = Failure(failure);

      expect(success.isSuccess, isTrue);
      expect(failed.isSuccess, isFalse);
      expect(
        failed.when(success: (_) => 'saved', failure: (e) => e.code.name),
        'conflict',
      );
    });
  });
}
