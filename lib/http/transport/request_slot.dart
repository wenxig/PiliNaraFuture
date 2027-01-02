import 'dart:async';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/observability/activity.dart';

/// Owns one visible read. Pagination joins pending work, while a changed
/// query replaces it. The identity guard also covers non-cancellable loads
/// and an A → B → A sequence where a string comparison would be insufficient.
final class RequestSlot {
  ReadAttempt? _active;
  bool _closed = false;
  bool get busy => _active != null;
  Future<void>? get pending => _active?._done.future;
  CancelToken? get token => _active?.token;

  Future<void> run(
    Future<void> Function(ReadAttempt attempt) task, {
    bool replace = false,
  }) {
    if (_closed) return Future<void>.value();
    final pending = _active;
    if (pending != null && !replace) return pending._done.future;
    final attempt = _active = ReadAttempt._();
    ResourceWindow.opened(ResourceKind.read);
    pending?._cancel();
    attempt._done.complete(
      Future<void>.sync(() => task(attempt)).whenComplete(() {
        ResourceWindow.released(ResourceKind.read);
        attempt._current = false;
        if (identical(attempt, _active)) _active = null;
      }),
    );
    return attempt._done.future;
  }

  void invalidate() {
    final active = _active;
    _active = null;
    active?._cancel();
  }

  void close() {
    _closed = true;
    invalidate();
  }
}

final class ReadAttempt {
  ReadAttempt._();
  final _done = Completer<void>();
  bool _current = true;
  bool get current => _current;
  CancelToken? _token;

  CancelToken get token {
    if (_token case final existing?) return existing;
    final token = _token = CancelToken();
    if (!_current) token.cancel();
    return token;
  }

  void _cancel() {
    _current = false;
    _token?.cancel();
  }
}
