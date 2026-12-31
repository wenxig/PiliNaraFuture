import 'dart:async';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

typedef LoginCode = ({String authCode, String url});

enum ScanState { waiting, expired, accepted, failed }

/// Exactly one current code. Losing visibility silences polling, but the
/// server's time limit still applies while a tab is hidden or the app sleeps.
final class QrLogin {
  QrLogin({
    required this._issue,
    required this._poll,
    required this._accept,
    Duration Function()? now,
  }) : _now = now ?? _clock();

  static Duration Function() _clock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  static const _seconds = 180;
  final Duration Function() _now;
  final Future<LoadingState<LoginCode>> Function() _issue;
  final Future<LoadingState<LoginAccount>> Function(String code) _poll;
  final Future<void> Function(LoginAccount account) _accept;
  final code = signal(LoadingState<LoginCode>.loading());
  final remaining = signal(_seconds);
  final state = signal(ScanState.waiting);
  final message = signal('');
  late Duration _issuedAt;
  bool _visible = false;
  bool _disposed = false;
  bool _submitting = false;
  bool _issuing = false;
  bool _polling = false;
  int _revision = 0;
  Timer? _timer;

  bool _current(int revision) => !_disposed && revision == _revision;

  Future<void> setVisible(bool visible) async {
    if (_disposed || _visible == visible) return;
    _visible = visible;
    if (!visible || _submitting || _issuing) return;
    if (_timer == null || !_hasTime()) await refresh();
  }

  Future<void> refresh() async {
    if (_disposed || _submitting) return;
    final revision = ++_revision;
    _timer?.cancel();
    _timer = null;
    _issuing = true;
    _polling = false;
    code.value = LoadingState<LoginCode>.loading();
    remaining.value = _seconds;
    state.value = ScanState.waiting;
    message.value = '';
    try {
      final result = await _issue();
      if (!_current(revision)) return;
      code.value = result;
      if (result case Success(:final response)) {
        _issuedAt = _now();
        _timer = Timer.periodic(
          const Duration(seconds: 1),
          (_) => _tick(revision, response.authCode),
        );
      }
    } catch (_) {
      if (_current(revision)) {
        code.value = const Failure(null, kind: FailureKind.network);
      }
    } finally {
      if (_current(revision)) _issuing = false;
    }
  }

  bool _hasTime() {
    final seconds = _seconds - (_now() - _issuedAt).inSeconds;
    if (seconds <= 0) {
      _expire();
      return false;
    }
    remaining.value = seconds;
    return true;
  }

  void _expire() {
    _timer?.cancel();
    _timer = null;
    remaining.value = 0;
    state.value = ScanState.expired;
  }

  Future<void> _tick(int revision, String key) async {
    if (!_current(revision) || !_hasTime() || _polling || !_visible) return;
    _polling = true;
    try {
      final result = await _poll(key);
      if (!_current(revision) || _timer == null || !_hasTime() || !_visible) {
        return;
      }
      switch (result) {
        case Success(:final response):
          _timer?.cancel();
          _timer = null;
          state.value = ScanState.accepted;
          _submitting = true;
          await _accept(response);
        case Failure(code: 86038):
          _expire();
        case Failure(:final errMsg):
          message.value = errMsg ?? '';
          state.value = ScanState.waiting;
        case Loading():
          break;
      }
    } catch (_) {
      // A transport failure can recover on the next tick. An accepted code
      // must never be resubmitted if the local write failed.
      if (_current(revision) && (_submitting || _timer != null)) {
        state.value = ScanState.failed;
      }
    } finally {
      if (_current(revision)) {
        _polling = false;
        _submitting = false;
      }
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
  }
}
