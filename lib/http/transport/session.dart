import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:dio_http2_adapter/dio_http2_adapter.dart';
import 'package:pilinarafuture/http/transport/executor.dart';
import 'package:synchronized/synchronized.dart';

typedef ConnectionAdapters = ({HttpClientAdapter api, HttpClientAdapter media});

/// Own both connection pools and the single connectivity subscription.
/// Request clients and interceptors stay attached when network policy changes.
final class NetworkSession {
  NetworkSession({
    required Dio api,
    required Dio media,
    required this._refreshPolicy,
    required this._createAdapters,
    this._forceOnNetworkChange = false,
    this._debounce = const Duration(milliseconds: 500),
  }) : client = RequestExecutor(api, resources: () => media);

  final RequestExecutor client;
  final Future<bool> Function() _refreshPolicy;
  final ConnectionAdapters Function()? _createAdapters;
  final bool _forceOnNetworkChange;
  final Duration _debounce;

  final _changes = Lock();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _timer;
  Future<void>? _closing;
  bool _closed = false;

  void watch(
    Stream<List<ConnectivityResult>> changes,
    void Function(Object error, StackTrace stack) onError,
  ) {
    if (_closed || _subscription != null || _createAdapters == null) return;
    _subscription = changes.listen((event) {
      _timer?.cancel();
      if (_closed ||
          event.isEmpty ||
          event.every((c) => c == ConnectivityResult.none)) {
        return;
      }
      _timer = Timer(_debounce, () {
        unawaited(refreshProxy(networkChanged: true).catchError(onError));
      });
    }, onError: onError);
  }

  Future<void> refreshProxy({bool networkChanged = false}) =>
      _changes.synchronized(() async {
        final factory = _createAdapters;
        if (_closed || factory == null) return;
        final changed = await _refreshPolicy();
        if (_closed || (!changed && !networkChanged)) return;
        final old = (
          api: client.api.httpClientAdapter,
          media: client.resources.httpClientAdapter,
        );
        final next = factory();
        client.api.httpClientAdapter = next.api;
        client.resources.httpClientAdapter = next.media;
        final force = networkChanged && _forceOnNetworkChange;
        _closeAdapter(old.api, force);
        _closeAdapter(old.media, force);
      });

  // dio_http2_adapter 2.9 closes the connection manager, leaving the
  // separately supplied fallback adapter to its owner.
  static void _closeAdapter(HttpClientAdapter adapter, bool force) {
    _closeFallback(adapter, force);
    adapter.close(force: force);
  }

  static void _closeFallback(HttpClientAdapter adapter, bool force) {
    if (adapter is Http2Adapter) adapter.fallbackAdapter.close(force: force);
  }

  Future<void> close() => _closing ??= _shutdown();

  Future<void> _shutdown() async {
    _closed = true;
    _timer?.cancel();
    final pending = _subscription?.cancel();
    _subscription = null;
    for (final dio in [client.api, client.resources]) {
      _closeFallback(dio.httpClientAdapter, true);
      dio.close(force: true);
    }
    await pending;
    await _changes.synchronized(() {});
  }
}
