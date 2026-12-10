import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'browser_transport_stub.dart'
    if (dart.library.js_interop) 'browser_transport.dart';

/// Independent clients for Bilibili APIs and media share the browser transport
/// without inheriting the main client's account and retry interceptors.
Dio createBiliClient([BaseOptions? options]) {
  final client = Dio(options);
  if (kIsWeb) client.httpClientAdapter = createWebTransport();
  return client;
}
