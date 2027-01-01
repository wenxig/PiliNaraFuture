import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/features/danmaku/data/mask/parser.dart';
import 'package:pilinarafuture/features/danmaku/data/mask/ranges.dart';
import 'package:pilinarafuture/observability/performance.dart';

typedef MaskDecoder = Future<WebMaskSegmentData> Function(Uint8List bytes);

/// Each read belongs to one source and one request. Replacing the source
/// cancels pending subrequests, backoff and publication of a decoded frame.
final class MaskSource {
  const MaskSource({
    this.load = loadMaskRange,
    this.decode = _decode,
    this.retryDelay = const Duration(seconds: 2),
  });
  final DanmakuMaskRangeLoader load;
  final MaskDecoder decode;
  final Duration retryDelay;

  static Future<WebMaskSegmentData> _decode(Uint8List bytes) =>
      compute(parseWebMaskSegment, bytes, debugLabel: 'danmaku-mask');

  Future<WebMaskIndex> index(String url, CancelToken token) async {
    final head = await _read(url, 0, 15, token);
    final header = parseWebMaskHeader(head.bytes);
    final end = 16 + header.segmentCount * 16 - 1;
    if (end >= head.totalLength) {
      throw const FormatException('Invalid webmask index range');
    }
    final table = await _read(url, 16, end, token);
    _checkLength(table, head.totalLength);
    return parseWebMaskTable(header, table.bytes, head.totalLength);
  }

  Future<WebMaskSegmentData> segment(
    String url,
    WebMaskIndex index,
    int number,
    CancelToken token,
  ) async {
    final span = index.segments[number];
    final range = await _read(url, span.start, span.end - 1, token);
    _checkLength(range, index.totalLength);
    final segment = await appPerformance.measure(
      Operation.maskDecode,
      () => decode(range.bytes),
      classify: (_) => token.isCancelled ? Outcome.cancelled : Outcome.success,
    );
    _active(token);
    return segment;
  }

  static void _checkLength(DanmakuMaskRange range, int expected) {
    if (range.totalLength != expected) {
      throw const FormatException('Inconsistent webmask total length');
    }
  }

  static void _active(CancelToken token) {
    if (token.cancelError case final error?) throw error;
  }

  Future<DanmakuMaskRange> _read(
    String url,
    int start,
    int end,
    CancelToken token,
  ) async {
    _active(token);
    late final DanmakuMaskRange result;
    try {
      result = await load(url, start, end, token);
    } on DanmakuMaskTransientException {
      _active(token);
      final ready = Completer<void>();
      final timer = Timer(retryDelay, ready.complete);
      try {
        await Future.any<void>([
          ready.future,
          token.whenCancel.then<void>((_) {}),
        ]);
      } finally {
        timer.cancel();
      }
      _active(token);
      result = await load(url, start, end, token);
    }
    _active(token);
    return result;
  }
}
