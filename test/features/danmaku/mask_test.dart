import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/data/mask/parser.dart';
import 'package:pilinarafuture/features/danmaku/data/mask/ranges.dart';
import 'package:pilinarafuture/features/danmaku/data/mask/source.dart';
import 'package:pilinarafuture/features/danmaku/rendering/mask/controller.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/dm_mask.dart';
import 'package:pilinarafuture/observability/performance.dart';

const _url = 'https://invalid.test/mask?private-value';
const _mask = DmMask(cid: 1, plat: 1, fps: 24, time: 0, maskUrl: _url);

Uint8List _indexBytes() {
  final data = ByteData(64)
    ..setUint32(0, 0x4d41534b)
    ..setUint32(4, 1)
    ..setUint32(12, 3);
  for (var i = 0; i < 3; i++) {
    data
      ..setInt64(16 + 16 * i, 2000 * i)
      ..setInt64(24 + 16 * i, 64 + i);
  }
  return data.buffer.asUint8List();
}

DanmakuMaskRange _chunk(int start, int end) {
  final bytes = Uint8List.fromList([..._indexBytes(), 0, 1, 2]);
  return decodeMaskRange(
    start,
    end,
    'bytes $start-$end/67',
    Uint8List.sublistView(bytes, start, end + 1),
  );
}

WebMaskSegmentData _segment(int number) => WebMaskSegmentData([
  WebMaskFrameData(
    timeMs: number * 2000,
    viewBox: const [0, 0, 100, 100],
    paths: [
      WebMaskPathData(
        data: 'M0 0H${40 + number}V100H0Z',
        transform: const [1, 0, 0, 1, 0, 0],
      ),
    ],
  ),
]);

Future<void> _turn() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(appPerformance.clear);

  test('mask range requires exact offsets, byte count and a valid representation length', () {
    for (final header in [
      null,
      'bytes 1-3/7',
      'bytes 2-4/*',
      'bytes 2-4/4',
      'bytes 2-3/8',
    ]) {
      expect(
        () => decodeMaskRange(2, 4, header, [1, 2, 3]),
        throwsFormatException,
      );
    }
    expect(
      () => decodeMaskRange(2, 4, 'bytes 2-4/8', [1, 2]),
      throwsFormatException,
    );
    expect(decodeMaskRange(2, 4, 'BYTES 2-4/8', [1, 2, 3]).totalLength, 8);
  });

  test('frame and segment boundaries have distinct pre-roll rules', () {
    final table = ByteData.sublistView(_indexBytes(), 16)
      ..setInt64(0, 200)
      ..setInt64(16, 200);
    final index = parseWebMaskTable(
      const WebMaskHeader(segmentCount: 3),
      table.buffer.asUint8List(16),
      67,
    );
    expect(index.segmentFor(0), 0);
    expect(index.segmentFor(200), 1);
    expect(index.segmentFor(8000), 2);
    const frames = WebMaskSegmentData([
      WebMaskFrameData.invalid(200),
      WebMaskFrameData.invalid(200),
    ]);
    expect(frames.frameFor(199), -1);
    expect(frames.frameFor(200), 1);
    expect(
      () => parseWebMaskTable(
        const WebMaskHeader(segmentCount: 3),
        Uint8List(4),
        67,
      ),
      throwsFormatException,
    );
    table.setInt64(24, 64);
    expect(
      () => parseWebMaskTable(
        const WebMaskHeader(segmentCount: 3),
        table.buffer.asUint8List(16),
        67,
      ),
      throwsFormatException,
    );
  });

  test(
    'production worker decodes a real gzip payload and skips only a broken SVG',
    () async {
      final bytes = BytesBuilder();
      for (final text in [
        '<broken/>',
        '<svg viewBox="0 0 100 100"><path d="M0 0H30V100H0Z"/></svg>',
      ]) {
        final uri = utf8.encode(
          'data:image/svg+xml;base64,${base64.encode(utf8.encode(text))}',
        );
        final frame = ByteData(12)
          ..setInt32(0, uri.length)
          ..setInt32(8, bytes.length == 0 ? 0 : 40);
        bytes
          ..add(frame.buffer.asUint8List())
          ..add(uri);
      }
      final encoded = Uint8List.fromList(gzip.encode(bytes.toBytes()));
      final source = MaskSource(
        load: (url, start, end, token) async =>
            DanmakuMaskRange(bytes: encoded, totalLength: encoded.length),
      );
      final result = await source.segment(
        _url,
        WebMaskIndex(
          segments: [
            WebMaskSegmentIndex(timeMs: 0, start: 0, end: encoded.length),
          ],
          totalLength: encoded.length,
        ),
        0,
        CancelToken(),
      );
      expect(result.frames.map((frame) => frame.isValid), [false, true]);
      expect(result.frameFor(39), 0);
      expect(result.frameFor(40), 1);
    },
  );

  test('one retry for a temporary error, cancellation interrupts backoff without another request', () async {
    var requests = 0;
    final source = MaskSource(
      load: (url, start, end, token) async {
        if (requests++ == 0) throw const DanmakuMaskTransientException(503);
        return _chunk(start, end);
      },
      retryDelay: Duration.zero,
    );
    expect((await source.index(_url, CancelToken())).segments, hasLength(3));
    expect(requests, 3);
    final token = CancelToken();
    final waiting = MaskSource(
      load: (url, start, end, token) {
        requests++;
        throw const DanmakuMaskTransientException(429);
      },
      retryDelay: const Duration(hours: 1),
    );
    final stopped = expectLater(
      waiting.index(_url, token),
      throwsA(isA<DioException>()),
    );
    await _turn();
    token.cancel();
    await stopped;
    expect(requests, 4);
  });

  test('only transitions count as lookups, prefetch is shared and the report omits URLs', () async {
    final waiting = Completer<WebMaskSegmentData>();
    final ranges = <(int, int)>[];
    final controller = DanmakuMaskController(
      enabledReader: () => true,
      source: MaskSource(
        load: (url, start, end, token) async {
          ranges.add((start, end));
          return _chunk(start, end);
        },
        decode: (bytes) async =>
            bytes.first == 1 ? waiting.future : _segment(bytes.first),
      ),
    );
    addTearDown(controller.dispose);
    appPerformance.start();
    controller.setSource(_mask);
    for (var i = 0; i < 100; i++) {
      controller.updatePosition(Duration(milliseconds: i));
    }
    await _turn();
    expect(ranges, [(0, 15), (16, 63), (64, 64)]);
    final first = controller.frame.value;
    expect(first, isNotNull);
    for (var i = 1000; i < 1800; i++) {
      controller.updatePosition(Duration(milliseconds: i));
    }
    expect(controller.frame.value, same(first));
    controller.updatePosition(const Duration(seconds: 2));
    expect(controller.frame.value, isNull);
    waiting.complete(_segment(1));
    await _turn();
    expect(controller.frame.value, isNotNull);
    controller.updatePosition(Duration.zero);
    expect(ranges, [(0, 15), (16, 63), (64, 64), (65, 65)]);
    await appPerformance.stop();
    final report = appPerformance.report!;
    expect(report.caches[CacheKind.maskSegment]!.toJson(), {
      'hits': 1,
      'shared': 1,
      'misses': 1,
    });
    expect(report.operations[Operation.maskIndex]!.duration.count, 1);
    expect(report.operations[Operation.maskSegment]!.duration.count, 2);
    expect(report.operations[Operation.maskDecode]!.duration.count, 2);
    expect(report.operations[Operation.maskOutline]!.duration.count, 3);
    expect(jsonEncode(report.toJson()), isNot(contains('private-value')));
  });

  test(
    'replaced and disposed sources ignore late decode and index completions',
    () async {
      final stale = Completer<WebMaskSegmentData>();
      final loading = Completer<DanmakuMaskRange>();
      final tokens = <CancelToken>[];
      final controller = DanmakuMaskController(
        enabledReader: () => true,
        source: MaskSource(
          load: (url, start, end, token) async {
            tokens.add(token);
            if (url == 'second') return loading.future;
            return _chunk(start, end);
          },
          decode: (bytes) => stale.future,
        ),
      );
      appPerformance.start();
      controller.setSource(_mask);
      await _turn();
      controller.setSource(
        const DmMask(cid: 2, plat: 1, fps: 24, time: 0, maskUrl: 'second'),
      );
      expect(tokens[2].isCancelled, isTrue);
      stale.complete(_segment(0));
      await _turn();
      expect(controller.frame.value, isNull);
      controller.dispose();
      expect(tokens.last.isCancelled, isTrue);
      loading.complete(_chunk(0, 15));
      controller.setSource(_mask);
      await _turn();
      expect(tokens, hasLength(4));
      await appPerformance.stop();
      final operations = appPerformance.report!.operations;
      expect(operations[Operation.maskSegment]!.outcomes[Outcome.cancelled], 1);
      expect(operations[Operation.maskIndex]!.outcomes[Outcome.cancelled], 1);
      expect(operations[Operation.maskDecode]!.outcomes[Outcome.cancelled], 1);
    },
  );
}
