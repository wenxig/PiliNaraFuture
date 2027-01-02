import 'dart:async';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:dio_http2_adapter/dio_http2_adapter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/http/transport/session.dart';

final class _Pool implements HttpClientAdapter {
  final stops = <bool>[];
  @override
  void close({bool force = false}) => stops.add(force);
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? data,
    Future<void>? cancelled,
  ) => throw StateError('no transport');
}

void main() {
  test(
    'a burst changes both pools once, preserves clients and closes fallback',
    () async {
      final events = StreamController<List<ConnectivityResult>>.broadcast(
        sync: true,
      );
      final fallback = _Pool(),
          media = _Pool(),
          updated = _Pool(),
          updatedMedia = _Pool();
      final api = Dio()
        ..httpClientAdapter = Http2Adapter(null, fallbackAdapter: fallback);
      final second = Dio()..httpClientAdapter = media;
      var refreshes = 0;
      final service = NetworkSession(
        api: api,
        media: second,
        refreshPolicy: () async {
          refreshes++;
          return false;
        },
        createAdapters: () => (api: updated, media: updatedMedia),
        forceOnNetworkChange: true,
        debounce: Duration.zero,
      );
      void failOnError(Object error, StackTrace stack) =>
          fail('Unexpected error $error');
      service
        ..watch(events.stream, failOnError)
        ..watch(events.stream, failOnError);
      events
        ..add([ConnectivityResult.wifi])
        ..add([ConnectivityResult.none]);
      await Future<void>.delayed(Duration.zero);
      expect(refreshes, 0);
      events
        ..add([ConnectivityResult.wifi])
        ..add([ConnectivityResult.mobile]);
      await Future<void>.delayed(Duration.zero);
      expect(refreshes, 1);
      expect(fallback.stops, [true]);
      expect(media.stops, [true]);
      expect(api.httpClientAdapter, same(updated));
      expect(second.httpClientAdapter, same(updatedMedia));
      events.add([ConnectivityResult.wifi]);
      final done = service.close();
      expect(service.close(), same(done));
      await done;
      await Future<void>.delayed(Duration.zero);
      expect(refreshes, 1);
      expect(events.hasListener, isFalse);
      expect(updated.stops, [true]);
      expect(updatedMedia.stops, [true]);
      await events.close();
    },
  );
  test(
    'network shutdown during asynchronous policy lookup cannot recreate pools',
    () async {
      final entered = Completer<void>(), done = Completer<bool>();
      final fallback = _Pool(), media = _Pool();
      final service = NetworkSession(
        api: Dio()
          ..httpClientAdapter = Http2Adapter(null, fallbackAdapter: fallback),
        media: Dio()..httpClientAdapter = media,
        refreshPolicy: () {
          entered.complete();
          return done.future;
        },
        createAdapters: () => throw StateError('closed'),
      );
      final waiting = service.refreshProxy();
      await entered.future;
      final stop = service.close();
      done.complete(true);
      await Future.wait([stop, waiting]);
      await service.refreshProxy();
      expect(fallback.stops, [true]);
      expect(media.stops, [true]);
    },
  );
  test('manual setting changes drain in-flight connections without interrupting media', () async {
    final api = _Pool(), media = _Pool();
    var changed = false;
    final session = NetworkSession(
      api: Dio()..httpClientAdapter = api,
      media: Dio()..httpClientAdapter = media,
      refreshPolicy: () async => changed,
      createAdapters: () => (api: _Pool(), media: _Pool()),
      forceOnNetworkChange: true,
    );
    await session.refreshProxy();
    expect(api.stops, isEmpty);
    changed = true;
    await session.refreshProxy();
    expect(api.stops, [false]);
    expect(media.stops, [false]);
    await session.close();
  });
}
