import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:dio_http2_adapter/dio_http2_adapter.dart';
import 'package:flutter/foundation.dart' show kIsWeb, listEquals;

import 'package:pilinarafuture/http/bili_client.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/http/transport/codec.dart';
import 'package:pilinarafuture/http/transport/executor.dart';
import 'package:pilinarafuture/http/transport/session.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/settings/settings.dart';

final networkSession = _createSession();
RequestExecutor get biliHttp => networkSession.client;

NetworkSession _createSession() {
  final http2 = !kIsWeb && prefs.read(K.enableHttp2);
  final api = createBiliClient(_options(http2: http2))
    ..transformer = BackgroundTransformer();
  final media = createResourceClient(_options(http2: false))
    ..transformer = BackgroundTransformer();
  ConnectionAdapters create() => _adapters(
    http2: http2,
    allowBadCertificates: prefs.read(K.badCertificateCallback),
  );
  if (!kIsWeb) {
    final adapters = create();
    api.httpClientAdapter = adapters.api;
    media.httpClientAdapter = adapters.media;
  }
  return NetworkSession(
    api: api,
    media: media,
    refreshPolicy: _refreshPolicy,
    createAdapters: kIsWeb ? null : create,
    forceOnNetworkChange: PlatformUtils.isIOS,
  );
}

BaseOptions _options({required bool http2}) => BaseOptions(
  baseUrl: HttpString.apiBaseUrl,
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 10),
  headers: kIsWeb
      ? null
      : {
          'user-agent': 'Dart/3.6 (dart:io)',
          if (!http2) 'connection': 'keep-alive',
          'accept-encoding': 'br,gzip',
        },
  responseDecoder: WireCodec.text,
  validateStatus: (status) => status != null && status >= 200 && status < 300,
);

Future<bool> _refreshPolicy() async {
  final before = NetworkProxy.current;
  await NetworkProxy.refresh();
  final after = NetworkProxy.current;
  return before.mode != after.mode ||
      before.all != after.all ||
      before.http != after.http ||
      before.https != after.https ||
      !listEquals(before.bypass, after.bypass);
}

ConnectionAdapters _adapters({
  required bool http2,
  required bool allowBadCertificates,
}) {
  final fallback = IOHttpClientAdapter(
    createHttpClient: () => NetworkProxy.apiClient()
      ..idleTimeout = const Duration(seconds: 15)
      ..autoUncompress = false
      ..badCertificateCallback = allowBadCertificates
          ? (cert, host, port) => true
          : null,
  );
  final api = http2
      ? Http2Adapter(
          ConnectionManager(
            supportedProtocols: const ['h2', 'http/1.1'],
            idleTimeout: const Duration(seconds: 15),
            onClientCreate: (uri, config) {
              config
                ..proxy = NetworkProxy.current.tunnel(uri)
                ..onBadCertificate = allowBadCertificates ? (_) => true : null;
            },
          ),
          fallbackAdapter: fallback,
        )
      : fallback;
  // ResourceHttpOverrides applies the separately configured CDN proxy policy.
  final media = IOHttpClientAdapter(
    createHttpClient: () => HttpClient()..autoUncompress = false,
  );
  return (api: api, media: media);
}
