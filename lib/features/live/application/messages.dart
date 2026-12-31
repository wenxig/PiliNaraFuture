import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/observability/performance.dart';

abstract interface class RoomTransport {
  bool get active;
  Future<void> connect(void Function(RoomEvent message) receive);
  void close();
}

/// One subscription per room owner. Closing during token lookup or the
/// websocket handshake must also invalidate prefetch and late stream events.
final class RoomEvents {
  RoomEvents({
    required this.lookup,
    required this.onMessage,
    required this.onError,
  });

  final Future<RoomTransport?> Function(int) lookup;
  final void Function(RoomEvent) onMessage;
  final void Function(Object) onError;
  final _opening = RequestSlot();
  RoomTransport? _link;
  int? _room;
  Object? _owner;

  Future<void> start(
    int room, {
    void Function(bool Function() current)? prefetch,
  }) {
    if (_room == room) {
      if (_opening.pending case final pending?) return pending;
      if (_link?.active == true) return Future.value();
    }
    stop();
    final owner = _owner = Object();
    _room = room;
    bool current() => identical(_owner, owner);

    return _opening.run((request) async {
      await appPerformance.measure<Outcome>(Operation.liveConnect, () async {
        try {
          prefetch?.call(current);
          final link = await lookup(room);
          if (!request.current) {
            link?.close();
            return Outcome.cancelled;
          }
          if (link == null) return Outcome.failed;
          _link = link;
          await link.connect((message) {
            if (current() && link.active) onMessage(message);
          });
          if (!request.current) return Outcome.cancelled;
          return link.active ? Outcome.success : Outcome.failed;
        } catch (error) {
          if (!request.current) return Outcome.cancelled;
          _link?.close();
          _link = null;
          onError(error);
          return Outcome.failed;
        }
      }, classify: (outcome) => outcome);
    });
  }

  void stop() {
    _owner = null;
    _room = null;
    _opening.invalidate();
    final link = _link;
    _link = null;
    link?.close();
  }
}
