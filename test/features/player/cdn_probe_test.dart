import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/player/data/cdn_probe.dart';
import 'package:pilinarafuture/features/player/presentation/probe_result.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/video/play/url.dart';

import '../../http/support/recording_adapter.dart';

void main() {
  final sample = VideoItem(id: 80, quality: VideoQuality.high1080);
  const target = 'https://cdn.example.invalid/stream?signature=never-display';

  test(
    'throughput uses incremental bytes and time with a one-packet fallback',
    () {
      final meter = TransferMeter();
      expect(meter.snapshot(1000), isNull);
      expect(meter.chunk(10000, 1000), isFalse);
      expect(meter.snapshot(1000)?.megabytesPerSecond, 10);
      expect(meter.chunk(20000, 5000), isFalse);
      expect(meter.snapshot(5000)?.megabytesPerSecond, 5);
      expect(meter.chunk(1, 5001000), isTrue);
      expect(TransferMeter().chunk(2 * 1024 * 1024, 5), isTrue);
    },
  );

  test('identical URLs share a sample and streamed transfer and allow later retesting', () async {
    final adapter = RecordingAdapter(
      (_) => ResponseBody.fromBytes([1, 2], 206),
    );
    var samples = 0;
    final probe = CdnProbe(
      client: Dio()..httpClientAdapter = adapter,
      load: (_) async {
        samples++;
        return sample;
      },
    );
    addTearDown(probe.dispose);
    final results = await Future.wait(
      List.generate(9, (_) => probe.test((_) => target)),
    );
    expect(results, everyElement(isA<Throughput>()));
    expect(samples, 1);
    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.headers['Range'], 'bytes=0-2097151');
    expect(adapter.requests.single.responseType, ResponseType.stream);
    expect(await probe.test((_) => target), isA<Throughput>());
    expect(samples, 1);
    expect(adapter.requests, hasLength(2));
  });

  test('a delayed sample cannot start a download after dismissal', () async {
    final source = Completer<BaseItem?>();
    late CancelToken request;
    final adapter = RecordingAdapter(
      (_) => throw StateError('unexpected transfer'),
    );
    final probe = CdnProbe(
      client: Dio()..httpClientAdapter = adapter,
      load: (token) {
        request = token;
        return source.future;
      },
    );
    final pending = probe.test((_) => target);
    probe
      ..dispose()
      ..dispose();
    expect(request.isCancelled, isTrue);
    source.complete(sample);
    expect(await pending, ProbeIssue.cancelled);
    expect(adapter.requests, isEmpty);
    expect(probe.sample, isNull);
  });

  test(
    'dismissal cancels at most three active downloads and every queued request',
    () async {
      final streams = <StreamController<Uint8List>>[];
      final started = Completer<void>();
      final adapter = RecordingAdapter((_) {
        final stream = StreamController<Uint8List>();
        streams.add(stream);
        if (streams.length == 3) started.complete();
        return ResponseBody(stream.stream, 200);
      });
      final probe = CdnProbe(
        sample: sample,
        client: Dio()..httpClientAdapter = adapter,
      );
      final results = Future.wait(
        List.generate(20, (index) => probe.test((_) => '$target&item=$index')),
      );
      await started.future;
      expect(adapter.requests, hasLength(3));
      probe.dispose();
      for (final stream in streams) {
        unawaited(stream.close());
      }
      expect(await results, everyElement(ProbeIssue.cancelled));
      expect(adapter.requests, hasLength(3));
    },
  );

  test(
    'transport and missing-sample failures never display failure details',
    () async {
      var failedOnce = false;
      var denied = false;
      final adapter = RecordingAdapter((_) {
        if (denied) return ResponseBody.fromBytes([], 403);
        throw StateError(target);
      });
      final probe = CdnProbe(
        client: Dio()..httpClientAdapter = adapter,
        load: (_) async {
          if (failedOnce) return sample;
          failedOnce = true;
          return null;
        },
      );
      addTearDown(probe.dispose);
      expect(await probe.test((_) => target), ProbeIssue.noSample);
      expect(await probe.test((_) => target), ProbeIssue.failed);
      denied = true;
      expect(await probe.test((_) => target), ProbeIssue.rejected);
      for (final result in ProbeIssue.values) {
        expect(describeProbe(result), isNot(contains('never-display')));
      }
    },
  );
}
