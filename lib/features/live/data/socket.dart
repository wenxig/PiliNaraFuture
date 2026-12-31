import 'dart:async';
import 'dart:typed_data';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/live/application/messages.dart';
import 'package:pilinarafuture/features/live/data/packets.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/observability/performance.dart';

Future<RoomTransport?> roomSocket(int room) async {
  final account = activeAccounts.heartbeat;
  final result = await LiveHttp.liveRoomGetDanmakuToken(roomId: room);
  if (!identical(account, activeAccounts.heartbeat)) return null;
  final details = result.dataOrNull;
  if (details == null || details.hostList.isEmpty) return null;
  final servers = <Uri>[
    for (final host in details.hostList)
      if (host.host != null && host.wssPort != null)
        Uri(scheme: 'wss', host: host.host, port: host.wssPort, path: '/sub'),
  ];
  return _LiveSocket(
    servers,
    LivePackets.auth(roomId: room, userId: account.mid, token: details.token),
  );
}

final class _LiveSocket implements RoomTransport {
  _LiveSocket(this.servers, this.auth);

  final List<Uri> servers;
  final Uint8List auth;
  bool _closed = false;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _timer;

  @override
  bool get active => !_closed && _subscription != null;

  @override
  Future<void> connect(void Function(RoomEvent) receive) async {
    for (final server in servers) {
      if (_closed) return;
      try {
        final channel = _channel = WebSocketChannel.connect(server);
        await channel.ready;
        if (_closed) return;
        _subscription = channel.stream.listen(
          (data) {
            if (_closed || data is! Uint8List) return;
            final span = appPerformance.begin(Operation.liveMessages);
            final complete = LivePackets.decode(data, receive, _authenticated);
            span?.end(complete ? Outcome.success : Outcome.incomplete);
          },
          onDone: close,
          onError: (Object _) => close(),
        );
        channel.sink.add(auth);
        return;
      } catch (_) {
        if (_closed) return;
        _disconnect();
      }
    }
    throw StateError('all servers connect failed');
  }

  void _authenticated() {
    if (_closed || _timer != null) return;
    var sequence = 1;
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      try {
        _channel?.sink.add(LivePackets.heartbeat(sequence++));
      } catch (_) {
        close();
      }
    });
  }

  void _disconnect() {
    _timer?.cancel();
    _timer = null;
    _subscription?.cancel();
    _subscription = null;
    final channel = _channel;
    _channel = null;
    channel?.sink.close().ignore();
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    _disconnect();
  }
}
