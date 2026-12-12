import 'dart:async';

import 'package:flutter/foundation.dart';

class RestTimer extends ChangeNotifier {
  RestTimer({required this.onFinished, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final Future<void> Function() onFinished;
  final DateTime Function() _now;
  DateTime? endsAt;
  String? errorCode;
  bool completed = false;
  Duration? _pausedRemaining;
  Timer? _timer;
  bool _disposed = false;

  bool get isPaused => _pausedRemaining != null;

  Duration get remaining {
    final end = endsAt;
    if (end == null) return _pausedRemaining ?? Duration.zero;
    final value = end.difference(_now());
    return value.isNegative ? Duration.zero : value;
  }

  void start(Duration duration) {
    if (duration <= Duration.zero) throw ArgumentError.value(duration);
    _timer?.cancel();
    _pausedRemaining = null;
    endsAt = _now().toUtc().add(duration);
    errorCode = null;
    completed = false;
    _schedule();
    notifyListeners();
  }

  void pause() {
    if (endsAt == null) return;
    final left = remaining;
    if (left == Duration.zero) {
      unawaited(check());
      return;
    }
    _timer?.cancel();
    _timer = null;
    endsAt = null;
    _pausedRemaining = left;
    notifyListeners();
  }

  void resume() {
    final left = _pausedRemaining;
    if (left == null) return;
    _pausedRemaining = null;
    endsAt = _now().toUtc().add(left);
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
    _pausedRemaining = null;
    endsAt = null;
    completed = true;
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
    _pausedRemaining = null;
    endsAt = null;
    completed = false;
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
