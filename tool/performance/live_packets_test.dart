import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/tcp/live.dart';

Uint8List _batch(int count) {
  final buffer = BytesBuilder(copy: false);
  for (var index = 1; index <= count; index++) {
    final body = utf8.encode(
      jsonEncode({'cmd': 'DANMU_MSG', 'index': index, 'text': '测试消息'}),
    );
    final header = ByteData(16)
      ..setUint32(0, body.length + 16)
      ..setUint16(4, 16)
      ..setUint32(8, 5)
      ..setUint32(12, index);
    buffer
      ..add(header.buffer.asUint8List())
      ..add(body);
  }
  return buffer.takeBytes();
}

void main() {
  test('decode concatenated room messages with complete delivery', () {
    final stream = LiveMessageStream(
      streamToken: '',
      roomId: 1,
      uid: 0,
      servers: [],
    );
    var last = 0;
    var delivered = 0;
    void receive(dynamic message) {
      final index = message['index'] as int;
      if (index == last + 1) delivered++;
      last = index;
    }

    stream.addEventListener(receive);
    for (final count in [128, 1024, 4096, 16384]) {
      final bytes = _batch(count);
      final samples = <int>[];
      final totals = <int>[];
      for (var repeat = 0; repeat < 9; repeat++) {
        last = 0;
        delivered = 0;
        final clock = Stopwatch()..start();
        stream.onData(bytes);
        samples.add(clock.elapsedMicroseconds);
        totals.add(delivered);
      }
      // ignore: avoid_print
      print('PACKETS $count $totals $samples');
      expect(totals, everyElement(count));
    }
  });
}
