import 'dart:async';
import 'dart:collection';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/http/bili_client.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/observability/performance.dart';

sealed class ProbeResult {
  const ProbeResult();
}

final class Throughput extends ProbeResult {
  const Throughput(this.megabytesPerSecond);
  final double megabytesPerSecond;
}

enum ProbeIssue implements ProbeResult {
  cancelled,
  timeout,
  noSample,
  rejected,
  failed,
}

/// Counts elapsed time after the first packet. A one-packet response (including
/// a buffered browser response) can only be timed from the start of the request.
final class TransferMeter {
  int _received = 0;
  int? _firstUs;
  int _baseline = 0;
  static const byteLimit = 2 * 1024 * 1024;

  bool chunk(int bytes, int nowUs) {
    if (bytes <= 0) return false;
    _received += bytes;
    if (_firstUs == null) {
      _firstUs = nowUs;
      _baseline = _received;
    }
    return _received >= byteLimit || nowUs - _firstUs! >= 5000000;
  }

  Throughput? snapshot(int nowUs) {
    if (_firstUs case final start?
        when _received > _baseline && nowUs > start) {
      return Throughput((_received - _baseline) / (nowUs - start));
    }
    return _received > 0 && nowUs > 0 ? Throughput(_received / nowUs) : null;
  }
}

/// One dialog owns its pending sample, unique transfers and cancellation.
/// No URL or transport error is retained in the result or the trace.
final class CdnProbe {
  CdnProbe({
    this._sample,
    Future<BaseItem?> Function(CancelToken)? load,
    this._client,
  }) : _load = load ?? _video;

  final Future<BaseItem?> Function(CancelToken) _load;
  final _samples = InFlight<int, BaseItem?>();
  final _probes = InFlight<String, ProbeResult>();
  final _sampleToken = CancelToken();
  final _active = <CancelToken>{};
  final _waiting = Queue<Completer<bool>>();
  int _running = 0;
  Dio? _client;
  BaseItem? _sample;
  BaseItem? get sample => _sample;
  bool get _closed => _sampleToken.isCancelled;

  static Future<BaseItem?> _video(CancelToken token) async {
    final result = await VideoHttp.videoUrl(
      cid: 196018899,
      bvid: 'BV1fK4y1t7hj',
      qn: VideoQuality.high1080.code,
      tryLook: false,
      videoType: VideoType.ugc,
      cancelToken: token,
    );
    return result.dataOrNull?.dash?.video?.firstOrNull;
  }

  Future<ProbeResult> test(String Function(BaseItem sample) select) async {
    if (_closed) return ProbeIssue.cancelled;
    try {
      final item =
          _sample ??
          await _samples.run(0, () async {
            final loaded = await _load(_sampleToken);
            if (!_closed) _sample = loaded;
            return loaded;
          });
      if (_closed) return ProbeIssue.cancelled;
      if (item == null) return ProbeIssue.noSample;
      final url = select(item);
      return await _probes.run(url, () => _schedule(url));
    } catch (_) {
      return _closed ? ProbeIssue.cancelled : ProbeIssue.failed;
    }
  }

  Future<ProbeResult> _schedule(String url) async {
    if (_running >= 3) {
      final ready = Completer<bool>();
      _waiting.add(ready);
      if (!await ready.future) return ProbeIssue.cancelled;
    } else {
      _running++;
    }
    try {
      if (_closed) return ProbeIssue.cancelled;
      return await appPerformance.measure(
        Operation.cdnProbe,
        () => _download(url),
        classify: (result) => switch (result) {
          Throughput() => Outcome.success,
          ProbeIssue.cancelled => Outcome.cancelled,
          _ => Outcome.failed,
        },
      );
    } finally {
      if (_waiting.isEmpty) {
        _running--;
      } else {
        _waiting.removeFirst().complete(true);
      }
    }
  }

  Dio get _dio => _client ??= createResourceClient(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'user-agent': BrowserUa.pc, 'referer': HttpString.baseUrl},
    ),
  );

  Future<ProbeResult> _download(String url) async {
    final token = CancelToken();
    _active.add(token);
    final meter = TransferMeter();
    final clock = Stopwatch()..start();
    ProbeResult? timed;
    final deadline = Timer(const Duration(seconds: 6), () {
      timed = meter.snapshot(clock.elapsedMicroseconds) ?? ProbeIssue.timeout;
      token.cancel();
    });
    try {
      final response = await _dio.get<ResponseBody>(
        url,
        options: Options(
          responseType: ResponseType.stream,
          headers: {'Range': 'bytes=0-${TransferMeter.byteLimit - 1}'},
        ),
        cancelToken: token,
      );
      await for (final chunk in response.data!.stream) {
        if (_closed) return ProbeIssue.cancelled;
        if (meter.chunk(chunk.length, clock.elapsedMicroseconds)) {
          break;
        }
      }
      if (_closed) return ProbeIssue.cancelled;
      return timed ??
          meter.snapshot(clock.elapsedMicroseconds) ??
          ProbeIssue.failed;
    } on DioException catch (error) {
      if (_closed) return ProbeIssue.cancelled;
      final status = error.response?.statusCode;
      if (status != null && status >= 400 && status < 500) {
        return ProbeIssue.rejected;
      }
      return timed ?? ProbeIssue.failed;
    } catch (_) {
      return _closed ? ProbeIssue.cancelled : timed ?? ProbeIssue.failed;
    } finally {
      deadline.cancel();
      _active.remove(token);
    }
  }

  void dispose() {
    if (_closed) return;
    _sampleToken.cancel();
    while (_waiting.isNotEmpty) {
      _waiting.removeFirst().complete(false);
    }
    for (final token in _active.toList()) {
      token.cancel();
    }
    _client?.close(force: true);
  }
}
