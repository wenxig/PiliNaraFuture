import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/live/application/messages.dart';
import 'package:pilinarafuture/features/live/data/packets.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/observability/activity.dart';
import 'package:pilinarafuture/observability/performance.dart';

Future<RoomTransport?> roomSocket(int room, CancelToken token) async {
  final account = activeAccounts.heartbeat;
  final result = await LiveHttp.liveRoomGetDanmakuToken(
    roomId: room,
    cancelToken: token,
  );
  if (token.isCancelled || !identical(account, activeAccounts.heartbeat)) {
    return null;
  }
  final details = result.dataOrNull;
  if (details == null || details.hostList.isEmpty) return null;
  final servers = <Uri>[
    for (final host in details.hostList)
      if (host.host != null && host.wssPort != null)
        Uri(scheme: 'wss', host: host.host, port: host.wssPort, path: '/sub'),
  ];
  if (servers.isEmpty) return null;
  return LiveSocket(
    servers,
    LivePackets.auth(roomId: room, userId: account.mid, token: details.token),
  );
}

typedef RoomChannel = ({
  Future<void> ready,
  Stream<Object?> messages,
  void Function(Uint8List) send,
  void Function() close,
});

RoomChannel _connect(Uri address) {
  final channel = WebSocketChannel.connect(address);
  return (
    ready: channel.ready,
    messages: channel.stream,
    send: channel.sink.add,
    close: () => channel.sink.close().ignore(),
  );
}

/// Try the declared servers in order. A transport is usable when the
/// server has acknowledged the subscription, not just the TCP connection.
final class LiveSocket implements RoomTransport {
  LiveSocket(
    this.servers,
    this._auth, {
    this.open = _connect,
    this.handshakeTimeout = const Duration(seconds: 8),
    this.heartbeat = const Duration(seconds: 30),
  });

  final List<Uri> servers;
  final Uint8List _auth;
  final RoomChannel Function(Uri) open;
  final Duration handshakeTimeout;
  final Duration heartbeat;
  bool _closed = false;
  _Session? _session;

  @override
  bool get active => _session?.active == true;

  @override
  Future<void> connect(
    void Function(RoomPacket) receive,
    void Function() disconnected,
  ) async {
    for (final address in servers) {
      if (_closed) return;
      try {
        final session = _session = _Session(
          open(address),
          receive,
          disconnected,
          heartbeat,
        );
        if (await session.authorize(_auth, handshakeTimeout)) return;
      } catch (_) {
        // The exception can contain transport details. Only surface a
        // generic failure after all supplied candidates have been tried.
      }
      _session?.close();
      _session = null;
    }
    if (!_closed) throw StateError('No live chat server available');
  }

  @override
  void close() {
    _closed = true;
    _session?.close();
    _session = null;
  }
}

final class _Session {
  _Session(this.channel, this.receive, this.disconnected, this.heartbeat) {
    ResourceWindow.opened(ResourceKind.liveChat);
  }
  final RoomChannel channel;
  final void Function(RoomPacket) receive;
  final void Function() disconnected;
  final Duration heartbeat;
  final _handshake = Completer<bool>();
  StreamSubscription<Object?>? _subscription;
  Timer? _timer;
  bool _closed = false;
  bool active = false;
  bool _sent = false;
  LiveBatch? _batch;
  TraceSpan? _span;
  Timer? _next;
  static const _perTurn = 64;

  Future<bool> authorize(Uint8List auth, Duration timeout) {
    _timer = Timer(timeout, close);
    _subscription = channel.messages.listen(
      _handle,
      onDone: _lost,
      onError: (Object _) => _lost(),
    );
    unawaited(_sendAuth(auth));
    return _handshake.future;
  }

  Future<void> _sendAuth(Uint8List auth) async {
    try {
      await channel.ready;
      if (!_closed) {
        _sent = true;
        channel.send(auth);
      }
    } catch (_) {
      _lost();
    }
  }

  void _handle(Object? frame) {
    if (_closed || frame is! Uint8List) return;
    _span = appPerformance.begin(Operation.liveMessages);
    _batch = LiveBatch(frame, _receive, _authenticated, rejected: _lost);
    _read();
  }

  void _receive(RoomPacket packet) {
    if (active) receive(packet);
  }

  void _read() {
    if (_closed) return;
    final batch = _batch!;
    try {
      batch.read(limit: _perTurn);
      if (_closed) return;
      if (batch.pending) {
        if (!_subscription!.isPaused) _subscription!.pause();
        _next = Timer(Duration.zero, _read);
        return;
      }
      _span?.end(batch.complete ? Outcome.success : Outcome.incomplete);
    } catch (_) {
      _span?.end(Outcome.failed);
    }
    _span = null;
    _batch = null;
    _next = null;
    if (_subscription?.isPaused == true) _subscription?.resume();
  }

  void _authenticated() {
    if (_closed || !_sent || active) return;
    active = true;
    _handshake.complete(true);
    _timer?.cancel();
    var sequence = 1;
    _timer = Timer.periodic(heartbeat, (_) {
      try {
        channel.send(LivePackets.heartbeat(sequence++));
      } catch (_) {
        _lost();
      }
    });
  }

  void _lost() {
    if (_closed) return;
    final notify = active;
    close();
    if (notify) disconnected();
  }

  void close() {
    if (_closed) return;
    _closed = true;
    ResourceWindow.released(ResourceKind.liveChat);
    active = false;
    if (!_handshake.isCompleted) _handshake.complete(false);
    _timer?.cancel();
    _next?.cancel();
    _batch?.cancel();
    _batch = null;
    _span?.end(Outcome.cancelled);
    _span = null;
    _subscription?.cancel().ignore();
    channel.close();
  }
}
