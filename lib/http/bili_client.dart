import 'package:pilinarafuture/http/performance_interceptor.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:pilinarafuture/http/browser_transport_stub.dart'
    if (dart.library.js_interop) 'browser_transport.dart';

/// Independent clients for Bilibili APIs and media share the browser transport
/// without inheriting the main client's account and retry interceptors.
Dio createBiliClient([BaseOptions? options]) {
  final client = createApiClient(options)
    ..interceptors.add(PerformanceInterceptor.api());
  if (kIsWeb) client.httpClientAdapter = createWebTransport();
  return client;
}

Dio createResourceClient([BaseOptions? options]) {
  final client = Dio(options)
    ..interceptors.add(PerformanceInterceptor.resource());
  if (kIsWeb) client.httpClientAdapter = createWebTransport(resource: true);
  return client;
}
