import 'package:pilinarafuture/http/browser_relay.dart';

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:dio/dio.dart';

@JS('piliRequest')
external _Request _start(
  String method,
  String url,
  JSObject headers,
  JSUint8Array? body,
  int timeout,
  bool relayed,
);

extension type _Request(JSObject _) implements JSObject {
  external JSPromise<_Response> get result;
  external void abort();
}

extension type _Response(JSObject _) implements JSObject {
  external int get status;
  external String get headers;
  external JSArrayBuffer get body;
}

class BrowserTransport implements HttpClientAdapter {
  BrowserTransport({required this.resource});
  final bool resource;
  final _requests = <_Request>{};
  bool _closed = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Uint8List? body;
    if (requestStream != null) {
      final bytes = BytesBuilder(copy: false);
      await requestStream.forEach(bytes.add);
      body = bytes.takeBytes();
    }
    if (_closed) throw StateError('网络连接已关闭');
    final headers = {
      for (final entry in options.headers.entries)
        if (entry.value != null)
          entry.key: entry.value is Iterable
              ? (entry.value as Iterable).join(', ')
              : entry.value.toString(),
    };
    final timeout = options.receiveTimeout?.inMilliseconds ?? 0;
    final original = options.uri.toString();
    final url = BrowserRelay.current.route(original, resource: resource);
    final request = _start(
      options.method,
      url,
      headers.jsify() as JSObject,
      body?.toJS,
      timeout > 0 ? timeout : 60000,
      url != original,
    );
    _requests.add(request);
    cancelFuture?.then((_) {
      if (_requests.contains(request)) request.abort();
    });
    try {
      final response = await request.result.toDart;
      final resultHeaders = <String, List<String>>{};
      for (final line in response.headers.split('\n')) {
        final colon = line.indexOf(':');
        if (colon <= 0) continue;
        final name = line.substring(0, colon).toLowerCase();
        if (name == 'content-encoding' || name == 'content-length') continue;
        (resultHeaders[name] ??= []).add(line.substring(colon + 1).trim());
      }
      return ResponseBody.fromBytes(
        response.body.toDart.asUint8List(),
        response.status,
        headers: resultHeaders,
      );
    } finally {
      _requests.remove(request);
    }
  }

  @override
  void close({bool force = false}) {
    _closed = true;
    if (force) {
      for (final request in _requests) {
        request.abort();
      }
    }
  }
}

HttpClientAdapter createWebTransport({bool resource = false}) =>
    BrowserTransport(resource: resource);
