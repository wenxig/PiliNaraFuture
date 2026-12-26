import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/http/socks_bridge.dart';

void main() {
  for (final auth in [false, true]) {
    test('SOCKS5 ${auth ? "认证 CONNECT" : "无认证 HTTP"} 远端解析并保留首包', () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      final bridge = await SocksBridge.start(
        Uri(
          scheme: 'socks5',
          host: '127.0.0.1',
          port: server.port,
          userInfo: auth ? 'u:p' : '',
        ),
      );
      addTearDown(bridge.close);
      final client = await Socket.connect('127.0.0.1', bridge.endpoint.port);
      addTearDown(client.destroy);
      final basic = base64.encode(utf8.encode(bridge.endpoint.userInfo));
      final method = auth
          ? 'CONNECT media.invalid:443'
          : 'GET http://media.invalid/demo?q=1';
      client.write(
        '$method HTTP/1.1\r\nHost: media.invalid\r\nProxy-Authorization: Basic $basic\r\n\r\n${auth ? "ping" : ""}',
      );
      final peer = await server.first.timeout(const Duration(seconds: 3));
      addTearDown(peer.destroy);
      final bytes = StreamIterator(peer.expand((e) => e));
      Future<List<int>> read(int n) async => [
        for (var i = 0; i < n; i++)
          if (await bytes.moveNext()) bytes.current,
      ];
      expect(await read(3), [5, 1, auth ? 2 : 0]);
      peer.add([5, auth ? 2 : 0]);
      if (auth) {
        expect(await read(5), [1, 1, 117, 1, 112]);
        peer.add([1, 0]);
      }
      expect(await read(5), [5, 1, 0, 3, 13]);
      expect(ascii.decode(await read(13)), 'media.invalid');
      expect(await read(2), auth ? [1, 187] : [0, 80]);
      peer.add([5, 0, 0, 1, 127, 0, 0, 1, 0, 80, ...ascii.encode('pong')]);
      final expected = auth
          ? 'ping'
          : 'GET /demo?q=1 HTTP/1.1\r\nHost: media.invalid\r\nConnection: close\r\n\r\n';
      expect(ascii.decode(await read(expected.length)), expected);
      await peer.close();
      expect(
        await client.cast<List<int>>().transform(ascii.decoder).join(),
        auth ? 'HTTP/1.1 200 Connection Established\r\n\r\npong' : 'pong',
      );
    }, timeout: const Timeout(Duration(seconds: 8)));
  }
}
