import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/live/data/socket.dart';
import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/observability/report.dart';

import 'packet.dart';

final class _Channel {
  final ready = Completer<void>();
  final frames = StreamController<Object?>(sync: true);
  final sent = <Uint8List>[];
  int closes = 0;
  RoomChannel get channel => (
    ready: ready.future,
    messages: frames.stream,
    send: sent.add,
    close: () {
      closes++;
      unawaited(frames.close());
    },
  );
}

Uint8List _frame(int id) => packet(utf8.encode('{"id":$id}'));

void main() {
  final ack = packet(utf8.encode('{"code":0}'), op: 8);
  final auth = Uint8List.fromList([7]);
  late List<_Channel> channels;
  late LiveSocket socket;
  late List<int> delivered;
  late int lost;
  late Future<void> connected;

  void start() {
    channels = [];
    delivered = [];
    lost = 0;
    socket = LiveSocket(
      [
        Uri.parse('wss://first.invalid/sub'),
        Uri.parse('wss://second.invalid/sub'),
      ],
      auth,
      open: (address) {
        final channel = _Channel();
        channels.add(channel);
        return channel.channel;
      },
      handshakeTimeout: const Duration(seconds: 2),
      heartbeat: const Duration(seconds: 1),
    );
    connected = socket.connect(
      (msg) => delivered.add(msg['id'] as int),
      () => lost++,
    );
  }

  testWidgets(
    'a timeout fails over, only an acknowledged connection may emit or send heartbeats',
    (tester) async {
      final capture = Recording();
      start();
      final first = channels.single;
      first.ready.complete();
      await tester.pump(const Duration(seconds: 1));
      expect(first.sent, [auth]);
      expect(socket.active, isFalse);
      first.frames.add(_frame(0));
      await tester.pump(const Duration(seconds: 1));
      expect(first.closes, 1);
      expect(channels, hasLength(2));
      final next = channels.last;
      next.ready.complete();
      await tester.pump();
      next.frames.add(Uint8List.fromList([...ack, ..._frame(1)]));
      await connected;
      expect(delivered, [1]);
      expect(socket.active, isTrue);
      next.frames.add(ack);
      await tester.pump(const Duration(seconds: 2));
      expect(next.sent, hasLength(3));
      final data = ByteData.sublistView(next.sent.last);
      expect((data.getUint32(8), data.getUint32(12)), (2, 2));
      next.frames.addError(StateError('lost'));
      expect((socket.active, lost, next.closes), (false, 1, 1));
      await tester.pump(const Duration(seconds: 2));
      expect(next.sent, hasLength(3));
      socket.close();
      expect(next.closes, 1);
      final lifetime = capture.report().activity[ResourceKind.liveChat]!;
      expect(
        (lifetime.opened, lifetime.released, lifetime.remaining),
        (2, 2, 0),
      );
    },
  );

  testWidgets(
    'a rejected subscription falls through immediately, handshake errors stay generic',
    (tester) async {
      start();
      final first = channels.single;
      first.ready.complete();
      await tester.pump();
      first.frames.add(packet(utf8.encode('{"code":-1}'), op: 8));
      await tester.pump();
      expect(channels, hasLength(2));
      final failed = expectLater(
        connected,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            isNot(contains('secret')),
          ),
        ),
      );
      channels.last.ready.completeError(StateError('private-secret'));
      await failed;
      expect(channels.map((c) => c.closes), [1, 1]);
      expect(lost, 0);
    },
  );

  testWidgets(
    'stopping an unresolved handshake does not wait or dial another server',
    (tester) async {
      start();
      final first = channels.single;
      socket.close();
      await connected;
      first.ready.complete();
      await tester.pump(const Duration(seconds: 5));
      expect(channels, hasLength(1));
      expect((first.closes, first.sent.length, lost), (1, 0, 0));
    },
  );

  for (final stop in [false, true]) {
    test(
      'large frames yield in order and release their tail on close (stop=$stop)',
      () => fakeAsync((time) {
        start();
        final first = channels.single;
        first.ready.complete();
        time.flushMicrotasks();
        first.frames.add(ack);
        var authorized = false;
        unawaited(
          connected.then((_) {
            authorized = true;
          }),
        );
        time.flushMicrotasks();
        expect(authorized, isTrue);
        first.frames.add(
          Uint8List.fromList([for (var i = 1; i <= 200; i++) ..._frame(i)]),
        );
        expect(delivered, hasLength(64));
        expect(first.frames.isPaused, isTrue);
        first.frames.add(_frame(201));
        if (stop) socket.close();
        time.elapse(const Duration(milliseconds: 1));
        expect(delivered, List.generate(stop ? 64 : 201, (i) => i + 1));
        if (!stop) {
          expect(first.frames.isPaused, isFalse);
          unawaited(first.frames.close());
          time.flushMicrotasks();
          expect(first.frames.hasListener, isFalse);
        }
        socket.close();
        expect(lost, stop ? 0 : 1);
        expect(time.periodicTimerCount, 0);
        expect(time.nonPeriodicTimerCount, 0);
      }),
    );
  }
}
