import 'package:dio/dio.dart' show CancelToken;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/models_new/sponsor_block/user_info.dart';
import 'package:pilinarafuture/settings/segments.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef SegmentHealthCheck = Future<LoadingState<void>> Function({
  required String server,
  required CancelToken token,
});
typedef SegmentStatistics = Future<LoadingState<UserInfo>> Function({
  required String server,
  required String userId,
  required CancelToken token,
});

/// Server health and account statistics have different lifetimes. Switching
/// identity keeps the health probe alive. Switching server invalidates both.
final class SegmentStatus {
  SegmentStatus({
    required Settings settings,
    required this._check,
    required this._statistics,
  }) : _settings = settings {
    _stop = settings.observe({K.blockServer: _sync, K.blockUserID: _sync});
    _sync();
  }

  final Settings _settings;
  final SegmentHealthCheck _check;
  final SegmentStatistics _statistics;
  late final void Function() _stop;
  final _healthSlot = RequestSlot();
  final _userSlot = RequestSlot();
  final _healthy = signal<bool?>(null);
  final _user = signal(LoadingState<UserInfo>.loading());
  ReadonlySignal<bool?> get healthy => _healthy;
  ReadonlySignal<LoadingState<UserInfo>> get user => _user;
  String? _server, _id;

  void _sync() {
    final server = _settings.blockServer;
    final id = _settings.stored(K.blockUserID);
    final changed = _server != server;
    final loadUser = changed || id != _id;
    _server = server;
    _id = id;
    if (changed) refreshHealth();
    if (loadUser) refreshUser();
  }

  Future<void> refreshHealth() => _healthSlot.run((attempt) async {
    _healthy.value = null;
    final server = _settings.blockServer;
    bool ok;
    try {
      ok = (await _check(server: server, token: attempt.token)).isSuccess;
    } catch (_) {
      ok = false;
    }
    if (attempt.current && server == _settings.blockServer) _healthy.value = ok;
  }, replace: true);

  Future<void> refreshUser() => _userSlot.run((attempt) async {
    _user.value = LoadingState.loading();
    final server = _settings.blockServer;
    try {
      final id = await _settings.ensureBlockUserId();
      if (!attempt.current ||
          server != _settings.blockServer ||
          id != _settings.stored(K.blockUserID)) {
        return;
      }
      _id = id;
      final data = await _statistics(
        server: server,
        userId: id,
        token: attempt.token,
      );
      if (attempt.current &&
          server == _settings.blockServer &&
          id == _settings.stored(K.blockUserID)) {
        _user.value = data;
      }
    } catch (_) {
      if (attempt.current && server == _settings.blockServer) {
        _user.value = const Failure(null, kind: FailureKind.unavailable);
      }
    }
  }, replace: true);

  void dispose() {
    _stop();
    _healthSlot.close();
    _userSlot.close();
  }
}
