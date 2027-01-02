import 'dart:convert';
import 'dart:io' show zlib;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/live/data/packets.dart';

import 'packet.dart';

void main() {
  final first = packet(utf8.encode('{"id":1}'));
  final second = packet(utf8.encode('{"id":2}'), version: 1, header: 18);
  late List<int> ids;
  late int ready;
  bool decode(Uint8List bytes) => LivePackets.decode(bytes, (message) {
    if (message['id'] case final int id) ids.add(id);
  }, () => ready++);
  setUp(() {
    ids = [];
    ready = 0;
  });
  test('outgoing authentication and heartbeat retain all wire fields', () {
    expect(
      LivePackets.auth(roomId: 3, userId: 2, token: 'value'),
      packet(
        utf8.encode(
          '{"roomid":3,"uid":2,"protover":3,"platform":"web","type":2,"key":"value"}',
        ),
        version: 1,
        op: 7,
      ),
    );
    final heartbeat = packet([], version: 1, op: 2);
    ByteData.sublistView(heartbeat).setUint32(12, 12);
    expect(LivePackets.heartbeat(12), heartbeat);
  });

  test(
    'multiple batches, extended headers and control frames retain order',
    () {
      final packed = packet(zlib.encode([...first, ...second]), version: 2);
      final bytes = Uint8List.fromList([
        0,
        ...packet([], op: 8),
        ...first,
        ...packet([9], op: 3),
        ...packed,
        ...second,
        0,
      ]);
      expect(decode(Uint8List.sublistView(bytes, 1, bytes.length - 1)), isTrue);
      expect(ids, [1, 1, 2, 2]);
      expect(ready, 1);
    },
  );

  test('uncompressed Brotli block uses the inner packet header', () {
    // A single uncompressed block of 24 bytes, followed by the last empty block.
    expect(first, hasLength(24));
    expect(
      decode(packet([0x8b, 0x0b, 0x80, ...first, 0x03], version: 3)),
      isTrue,
    );
    expect(ids, [1]);
  });

  test('a malformed inner message cannot hide intact siblings', () {
    for (final broken in [
      packet([0xff]),
      packet([0x7b]),
      packet([0xff], version: 2),
      packet([1], version: 9),
    ]) {
      ids.clear();
      expect(
        decode(Uint8List.fromList([...first, ...broken, ...second])),
        isFalse,
      );
      expect(ids, [1, 2]);
    }
  });

  test(
    'truncated batches and impossible lengths stop at the last known boundary',
    () {
      for (var length = 1; length < first.length; length++) {
        expect(decode(Uint8List.sublistView(first, 0, length)), isFalse);
      }
      for (final (size, header) in [
        (0, 0),
        (0, 16),
        (15, 15),
        (24, 25),
        (25, 16),
        (0xffffffff, 16),
      ]) {
        final broken = Uint8List.fromList(first);
        ByteData.sublistView(broken)
          ..setUint32(0, size)
          ..setUint16(4, header);
        expect(decode(broken), isFalse);
      }
      expect(ids, isEmpty);
    },
  );

  test(
    'a cursor resumes inside a compressed batch, even after malformed input',
    () {
      final delivered = <int>[];
      final bytes = Uint8List.fromList([
        ...first,
        ...packet(
          zlib.encode([
            ...first,
            ...packet([0xff]),
            ...second,
          ]),
          version: 2,
        ),
        ...first,
      ]);
      final batch = LiveBatch(
        bytes,
        (msg) => delivered.add(msg['id'] as int),
        () {},
      )..read(limit: 3);
      expect(delivered, [1, 1]);
      expect(batch.pending, isTrue);
      batch.read(limit: 1);
      expect(batch.complete, isFalse);
      batch.read(limit: 2);
      expect(batch.pending, isFalse);
      expect(delivered, [1, 1, 2, 1]);
    },
  );
  test('reject malformed or unsuccessful subscription acknowledgements', () {
    for (final text in ['x', 'null', '{}', '{"code":-1}']) {
      expect(decode(packet(utf8.encode(text), op: 8)), isFalse);
    }
    expect(ready, 0);
    expect(
      decode(packet(utf8.encode('{"code":0}'), op: 8, version: 1)),
      isTrue,
    );
    expect(ready, 1);
  });

  test('large batches keep constant call depth', () {
    final bytes = Uint8List(first.length * 20000);
    for (var offset = 0; offset < bytes.length; offset += first.length) {
      bytes.setAll(offset, first);
    }
    expect(decode(bytes), isTrue);
    expect(ids, hasLength(20000));
  });
}
