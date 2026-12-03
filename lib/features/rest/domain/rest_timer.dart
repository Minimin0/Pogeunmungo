import 'dart:async';

import 'package:flutter/foundation.dart';

class RestTimer extends ChangeNotifier {
  RestTimer({required this.onFinished, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final Future<void> Function() onFinished;
  final DateTime Function() _now;
  DateTime? endsAt;
  String? errorCode;
  Timer? _timer;
  bool _disposed = false;

  Duration get remaining {
    final end = endsAt;
    if (end == null) return Duration.zero;
    final value = end.difference(_now());
    return value.isNegative ? Duration.zero : value;
  }

  void start(Duration duration) {
    if (duration <= Duration.zero) throw ArgumentError.value(duration);
    _timer?.cancel();
    endsAt = _now().toUtc().add(duration);
    errorCode = null;
    _schedule();
    notifyListeners();
  }

  Future<void> check() async {
    if (_disposed || endsAt == null) return;
    if (_now().toUtc().isBefore(endsAt!)) {
      _schedule();
      return;
    }
    _timer?.cancel();
    _timer = null;
    endsAt = null;
    notifyListeners();
    try {
      await onFinished();
    } catch (_) {
      errorCode = 'audioFailure';
      if (!_disposed) notifyListeners();
    }
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    endsAt = null;
    notifyListeners();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(remaining, () => unawaited(check()));
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
