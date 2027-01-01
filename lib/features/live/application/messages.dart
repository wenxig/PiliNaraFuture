import 'dart:async';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/observability/performance.dart';

abstract interface class RoomTransport {
  bool get active;
  Future<void> connect(
    void Function(RoomPacket message) receive,
    void Function() disconnected,
  );
  void close();
}

typedef RoomLookup = Future<RoomTransport?> Function(
  int room,
  CancelToken token,
);
typedef RoomPrefetch = void Function(
  bool Function() current,
  CancelToken token,
);

/// One owner covers prefetch, token lookup, handshake and any recovery.
final class RoomEvents {
  RoomEvents({
    required this.lookup,
    required this.onMessage,
    required this.onError,
    this.retryDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 3),
      Duration(seconds: 8),
    ],
  });

  final RoomLookup lookup;
  final void Function(RoomPacket) onMessage;
  final void Function(Object) onError;
  final List<Duration> retryDelays;
  final _opening = RequestSlot();
  RoomTransport? _link;
  int? _room;
  CancelToken? _owner;
  Timer? _retry;
  Timer? _stable;
  int _retries = 0;

  Future<void> start(int room, {RoomPrefetch? prefetch}) {
    if (_room == room) {
      if (_opening.pending case final pending?) return pending;
      if (_link?.active == true || _retry != null) return Future.value();
    }
    stop();
    final owner = _owner = CancelToken();
    _room = room;
    return _open(room, owner, prefetch: prefetch);
  }

  Future<void> _open(
    int room,
    CancelToken owner, {
    RoomPrefetch? prefetch,
    bool recovery = false,
  }) {
    bool current() => identical(_owner, owner);
    return _opening.run((request) async {
      final status = await appPerformance.measure<Outcome>(
        recovery ? Operation.liveReconnect : Operation.liveConnect,
        () async {
          try {
            prefetch?.call(current, owner);
            if (!request.current) return Outcome.cancelled;
            final link = await lookup(room, owner);
            if (!request.current) {
              link?.close();
              return Outcome.cancelled;
            }
            if (link == null) return Outcome.failed;
            _link = link;
            await link.connect(
              (message) {
                if (current() && identical(_link, link) && link.active) {
                  onMessage(message);
                }
              },
              () {
                if (!current() || !identical(link, _link)) return;
                _link = null;
                _scheduleRecovery(room, owner);
              },
            );
            if (!request.current) return Outcome.cancelled;
            if (!identical(link, _link)) return Outcome.failed;
            if (!link.active) {
              _closeLink();
              return Outcome.failed;
            }
            if (recovery) {
              _stable = Timer(const Duration(minutes: 1), () {
                if (current() && identical(link, _link)) _retries = 0;
              });
            }
            return Outcome.success;
          } catch (error) {
            if (!request.current) return Outcome.cancelled;
            _closeLink();
            if (!recovery) onError(error);
            return Outcome.failed;
          }
        },
        classify: (outcome) => outcome,
      );
      if (request.current &&
          recovery &&
          status == Outcome.failed &&
          _retry == null) {
        _scheduleRecovery(room, owner);
      }
    });
  }

  void _scheduleRecovery(int room, CancelToken owner) {
    _stable?.cancel();
    _stable = null;
    if (_retry != null || owner.isCancelled) return;
    if (_retries >= retryDelays.length) {
      onError(StateError('Live chat disconnected'));
      return;
    }
    _retry = Timer(retryDelays[_retries++], () {
      _retry = null;
      if (identical(_owner, owner)) {
        unawaited(_open(room, owner, recovery: true));
      }
    });
  }

  void _closeLink() {
    final link = _link;
    _link = null;
    link?.close();
  }

  void stop() {
    final owner = _owner;
    _owner = null;
    _room = null;
    _retry?.cancel();
    _retry = null;
    _stable?.cancel();
    _stable = null;
    _retries = 0;
    _opening.invalidate();
    owner?.cancel();
    _closeLink();
  }
}
