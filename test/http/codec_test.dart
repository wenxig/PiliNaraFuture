import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/http/transport/codec.dart';
import 'package:pilinarafuture/grpc/framing.dart';

void main() {
  final raw = utf8.encode('local fixture');
  test('identity and browser-decoded bytes are never inflated again', () {
    final compressed = Uint8List.fromList(gzip.encode(raw));
    expect(WireCodec.bytes(compressed, {}), same(compressed));
    expect(
      WireCodec.bytes(raw, {
        'Content-Encoding': ['identity'],
      }),
      same(raw),
    );
    expect(
      WireCodec.bytes([], {
        'content-encoding': ['br'],
      }),
      isEmpty,
    );
  });
  test(
    'decodes encodings in reverse order across combined and repeated headers',
    () {
      final body = zlib.encode(gzip.encode(raw));
      for (final values in [
        ['GZIP, deflate'],
        ['gzip', 'Deflate'],
      ]) {
        expect(WireCodec.bytes(body, {'Content-Encoding': values}), raw);
      }
      const br = [
        11,
        6,
        128,
        108,
        111,
        99,
        97,
        108,
        32,
        102,
        105,
        120,
        116,
        117,
        114,
        101,
        3,
      ];
      expect(
        WireCodec.bytes(br, {
          'content-encoding': ['br'],
        }),
        raw,
      );
      expect(
        () => WireCodec.bytes(raw, {
          'content-encoding': ['unknown'],
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'gRPC preserves offset, compression threshold and trailing metadata',
    () {
      for (final n in [0, 1, 64, 65, 1234]) {
        final data = Uint8List.fromList(List.generate(n, (i) => i & 255));
        final encoded = GrpcFrame.encode(data);
        expect(encoded.first, n > 64 ? 1 : 0);
        final padded = Uint8List.fromList([1, 2, ...encoded, 0x80, 0, 0, 0, 0]);
        expect(GrpcFrame.decode(Uint8List.sublistView(padded, 2)), data);
      }
    },
  );
  test(
    'malformed gRPC headers and lengths do not reach the protobuf parser',
    () {
      for (final data in [
        <int>[],
        [0, 0, 0, 0],
        [2, 0, 0, 0, 0],
        [0, 255, 255, 255, 255],
        [0, 0, 0, 0, 2, 1],
      ]) {
        expect(
          () => GrpcFrame.decode(Uint8List.fromList(data)),
          throwsFormatException,
        );
      }
      expect(
        () => GrpcFrame.decode(Uint8List.fromList([1, 0, 0, 0, 1, 1])),
        throwsA(anything),
      );
    },
  );
}
