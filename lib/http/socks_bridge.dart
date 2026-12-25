import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// HTTP/1, HTTP/2 CONNECT and mpv share one private SOCKS5 adapter. The
/// ephemeral local password keeps unrelated processes off the upstream.
final class SocksBridge {
  SocksBridge._(this._server, this.upstream) {
    final random = Random.secure();
    final token = base64Url.encode(
      List.generate(24, (_) => random.nextInt(256)),
    );
    endpoint = Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: _server.port,
      userInfo: 'local:$token',
    );
    _server.listen(_serve);
  }

  static Future<SocksBridge> start(Uri upstream) async => SocksBridge._(
    await ServerSocket.bind(InternetAddress.loopbackIPv4, 0),
    upstream,
  );

  final ServerSocket _server;
  final Uri upstream;
  late final Uri endpoint;
  static const _timeout = Duration(seconds: 15);

  Future<void> close() => _server.close();

  Future<void> _serve(Socket client) async {
    Socket? remote;
    final timer = Timer(_timeout, () {
      client.destroy();
      remote?.destroy();
    });
    try {
      final incoming = _Reader(client);
      final lines = (await incoming.headers()).split('\r\n');
      final first = lines.removeAt(0).split(' ');
      if (first.length != 3) throw const FormatException();
      final expected = 'Basic ${base64.encode(utf8.encode(endpoint.userInfo))}';
      if (!lines.any(
        (line) =>
            line.toLowerCase().startsWith('proxy-authorization:') &&
            line.substring(line.indexOf(':') + 1).trim() == expected,
      )) {
        client.write(
          'HTTP/1.1 407 Proxy Authentication Required\r\nConnection: close\r\nContent-Length: 0\r\n\r\n',
        );
        await client.flush();
        return;
      }
      final tunnel = first[0] == 'CONNECT';
      final target = Uri.parse(tunnel ? 'https://${first[1]}' : first[1]);
      if (target.host.isEmpty ||
          target.userInfo.isNotEmpty ||
          (!tunnel && target.scheme != 'http') ||
          target.port < 1 ||
          target.port > 65535) {
        throw const FormatException();
      }
      final socket = remote = await Socket.connect(
        upstream.host,
        upstream.port,
        timeout: _timeout,
      );
      final outgoing = _Reader(socket);
      await _connect(socket, outgoing, target);
      timer.cancel();
      if (tunnel) {
        client.write('HTTP/1.1 200 Connection Established\r\n\r\n');
      } else {
        final path = target.path.isEmpty ? '/' : target.path;
        final query = target.hasQuery ? '?${target.query}' : '';
        final headers = lines.where(
          (line) => !RegExp(
            r'^(proxy-[^:]*|connection):',
            caseSensitive: false,
          ).hasMatch(line),
        );
        socket.add(
          latin1.encode(
            '${first.first} $path$query HTTP/1.1\r\n${headers.join("\r\n")}\r\nConnection: close\r\n\r\n',
          ),
        );
      }
      await Future.any([
        client.addStream(outgoing.rest()),
        socket.addStream(incoming.rest()),
      ]);
    } catch (_) {
      if (timer.isActive) {
        try {
          client.write(
            'HTTP/1.1 502 Bad Gateway\r\nConnection: close\r\nContent-Length: 0\r\n\r\n',
          );
          await client.flush();
        } catch (_) {}
      }
    } finally {
      timer.cancel();
      remote?.destroy();
      client.destroy();
    }
  }

  Future<void> _connect(Socket socket, _Reader reader, Uri target) async {
    final method = upstream.userInfo.isEmpty ? 0 : 2;
    socket.add([5, 1, method]);
    final choice = await reader.take(2);
    if (choice[0] != 5 || choice[1] != method) throw const FormatException();
    if (method == 2) {
      final credentials = upstream.userInfo.split(':');
      final user = utf8.encode(Uri.decodeComponent(credentials.first));
      final pass = utf8.encode(Uri.decodeComponent(credentials.last));
      socket.add([1, user.length, ...user, pass.length, ...pass]);
      final reply = await reader.take(2);
      if (reply[0] != 1 || reply[1] != 0) throw const FormatException();
    }
    final ip = InternetAddress.tryParse(target.host);
    final name = utf8.encode(target.host);
    if (name.length > 255) throw const FormatException();
    socket.add([
      5,
      1,
      0,
      if (ip == null) ...[
        3,
        name.length,
        ...name,
      ] else ...[
        ip.type == InternetAddressType.IPv4 ? 1 : 4,
        ...ip.rawAddress,
      ],
      target.port >> 8,
      target.port & 255,
    ]);
    final reply = await reader.take(4);
    if (reply[0] != 5 || reply[1] != 0 || reply[2] != 0) {
      throw const FormatException();
    }
    final size = switch (reply[3]) {
      1 => 4,
      4 => 16,
      3 => (await reader.take(1)).first,
      _ => throw const FormatException(),
    };
    await reader.take(size + 2);
  }
}

/// Keep bytes that arrive in the same packet as the end of a handshake.
final class _Reader {
  _Reader(Socket socket) : iterator = StreamIterator(socket);
  final StreamIterator<Uint8List> iterator;
  Uint8List chunk = Uint8List(0);
  int offset = 0;

  Future<void> next() async {
    if (!await iterator.moveNext()) throw const FormatException();
    chunk = iterator.current;
    offset = 0;
  }

  Future<List<int>> take(int count) async {
    final bytes = <int>[];
    while (bytes.length < count) {
      if (offset == chunk.length) await next();
      bytes.add(chunk[offset++]);
    }
    return bytes;
  }

  Future<String> headers() async {
    final bytes = <int>[];
    while (bytes.length < 65536) {
      if (offset == chunk.length) await next();
      bytes.add(chunk[offset++]);
      final n = bytes.length;
      if (n >= 4 &&
          bytes[n - 1] == 10 &&
          bytes[n - 2] == 13 &&
          bytes[n - 3] == 10 &&
          bytes[n - 4] == 13) {
        return latin1.decode(bytes.sublist(0, n - 4));
      }
    }
    throw const FormatException();
  }

  Stream<Uint8List> rest() async* {
    if (offset < chunk.length) yield Uint8List.sublistView(chunk, offset);
    while (await iterator.moveNext()) {
      yield iterator.current;
    }
  }
}
