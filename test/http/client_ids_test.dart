import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/grpc/bilibili/metadata.pb.dart';
import 'package:pilinarafuture/http/client_ids.dart';
import 'package:pilinarafuture/utils/accounts/grpc_headers.dart';

void main() {
  test('generated identifiers retain the existing wire format', () {
    final buvid = ClientIds.generateBuvid();
    expect(buvid, matches(RegExp(r'^XY[0-9A-F]{35}$')));
    expect(buvid.substring(2, 5), [buvid[7], buvid[17], buvid[27]].join());
    expect(ClientIds.blockUserId(), matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(ClientIds.nonce(16), matches(RegExp(r'^[0-9a-z]{16}$')));
    final device = ClientIds.genDeviceId(now: DateTime(2026, 12, 31, 9, 8, 7));
    expect(device, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(device.substring(32, 46), '20261231090807');
    expect(ClientIds.dynamicRequestId(23), matches(RegExp(r'^23_\d+_\d{4}$')));
    expect(ClientIds.imageParameter(16, 16), hasLength(22));
  });

  test('metadata is derived only from the supplied session values', () {
    for (final key in [null, 'fixture']) {
      final headers = GrpcHeaders.newHeaders(buvid: 'example', accessKey: key);
      expect(headers['buvid'], 'example');
      expect(headers.containsKey('authorization'), key != null);
      final meta = Metadata.fromBuffer(
        base64Decode(headers['x-bili-metadata-bin']!),
      );
      expect(meta.buvid, 'example');
      expect(meta.accessKey, key ?? '');
    }
  });
}
