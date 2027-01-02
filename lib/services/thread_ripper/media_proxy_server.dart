/// Thread Ripper 的本地回环媒体代理。
///
/// 拦截播放器的媒体 Range 请求：路径 `/tr/<base64urlNoPad(originalUrl)>/<token>`
/// 先经 [SessionRegistry] 反查 [MediaDescriptor]，注入了 [MediaAccelerator]
/// 且命中时按 [AcceleratedResponse] 输出 206。加速失败时尝试候选地址续传；
/// registry miss、无 Range、HEAD 直接透传路径内的原始 URL。
///
/// 优雅降级是硬约束（spec：playback never fails because of Thread Ripper）：
/// 绑定失败置 [ThreadRipperProxy.disabled] 并让调用方保持 URL 直连；请求处理
/// 中的任何异常都不会让播放器看到非 CDN 式错误——未提交响应时补一次透传，
/// 仍失败才按 HTTP 语义回 502。透传与加速路径均为流式，不做整段缓冲。
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:pilinarafuture/domain/content_range.dart';
import 'package:pilinarafuture/services/thread_ripper/contracts.dart';
import 'package:pilinarafuture/services/thread_ripper/direct_fetcher.dart';
import 'package:pilinarafuture/services/thread_ripper/proxy_url.dart';
import 'package:pilinarafuture/services/thread_ripper/range_semantics.dart';
import 'package:pilinarafuture/services/thread_ripper/session_registry.dart';

/// 透传时原样回拷给播放器的上游响应头（dart:io 归一化小写键）。
const _passthroughHeaderNames = [
  'accept-ranges',
  'content-range',
  'content-type',
  'etag',
  'last-modified',
];

class ThreadRipperProxy {
  ThreadRipperProxy._({
    MediaHttpClient? httpClient,
    SessionRegistry? registry,
    this.bindPort = 0,
    this.stallTimeout = const Duration(seconds: 5),
  }) : httpClient = httpClient ?? MediaHttpClient(),
       registry = registry ?? SessionRegistry();

  /// 应用级单例：懒启动；绑定失败后 [disabled] 为 true，本次运行内
  /// 不再重试，URL 保持直连。
  static final ThreadRipperProxy instance = ThreadRipperProxy._();

  /// 测试专用独立实例，避免污染单例状态。
  @visibleForTesting
  factory ThreadRipperProxy.forTesting({
    MediaHttpClient? httpClient,
    SessionRegistry? registry,
    int bindPort,
    Duration stallTimeout,
  }) = ThreadRipperProxy._;

  /// 透传与调度器共用的媒体 HTTP 客户端形态。
  final MediaHttpClient httpClient;

  /// token → descriptor 注册表；由视频会话在换片/销毁时 [SessionRegistry.clear]。
  final SessionRegistry registry;

  /// 没有加速器或加速器未接手时，依次尝试已登记的候选地址。
  MediaAccelerator? accelerator;

  /// 仅测试可覆盖的绑定端口；生产恒为 0（临时端口）。
  final int bindPort;

  /// 分片长时间没有新字节时，切换到直连并从已交付的水位续传。
  final Duration stallTimeout;

  HttpServer? _server;
  int? _port;
  bool _disabled = false;

  /// 绑定失败后为 true：本次运行内永久禁用，调用方应保持 URL 直连。
  bool get disabled => _disabled;

  /// 当前监听端口；未启动时为 null。
  int? get port => _port;

  /// 懒启动本地代理并返回端口；已启动时幂等返回同端口。
  /// 绑定失败返回 null（不抛出）并置 [disabled]。
  Future<int?> start() async {
    final existing = _port;
    if (existing != null) return existing;
    if (_disabled) return null;
    final HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, bindPort);
    } catch (_) {
      // spec：本地端点不可用 → 改写对本次运行永久关闭
      _disabled = true;
      return null;
    }
    _server = server;
    _port = server.port;
    server.listen(_onRequest, onError: (_) {});
    return _port;
  }

  /// 干净关闭监听；已建立的响应允许自然结束。
  Future<void> close() async {
    final server = _server;
    _server = null;
    _port = null;
    if (server != null) {
      try {
        await server.close();
      } catch (_) {}
    }
  }

  Future<void> _onRequest(HttpRequest request) async {
    var committed = false;
    try {
      committed = await _dispatch(request);
      return;
    } catch (_) {
      // 代理内部异常：播放器绝不能看到非 CDN 式错误
    }
    if (committed) return; // 已开始输出，无法补救，交给播放器按 Range 重试
    // 尚未提交响应：按 spec 再给透传一次机会
    try {
      final parsed = parseProxyPath(request.uri.path);
      if (parsed == null) {
        await _sendStatus(request, HttpStatus.notFound);
        return;
      }
      committed = await _passthrough(
        request,
        parsed.url,
        rawRange: request.headers.value(HttpHeaders.rangeHeader),
      );
      if (committed) return;
    } catch (_) {}
    try {
      await _sendStatus(request, HttpStatus.badGateway);
    } catch (_) {}
  }

  /// 分发一个请求；返回响应是否已开始向播放器输出。
  Future<bool> _dispatch(HttpRequest request) async {
    final method = request.method;
    if (method != 'GET' && method != 'HEAD') {
      await _sendStatus(request, HttpStatus.methodNotAllowed);
      return true;
    }
    final parsed = parseProxyPath(request.uri.path);
    if (parsed == null) {
      await _sendStatus(request, HttpStatus.notFound);
      return true;
    }
    final rawRange = request.headers.value(HttpHeaders.rangeHeader);
    final range = parseRangeHeader(rawRange);
    // HEAD 与无（可解析）Range 的请求一律直接透传
    if (method == 'HEAD' || range == null) {
      return _passthrough(request, parsed.url, rawRange: rawRange);
    }
    final descriptor = registry.lookup(parsed.token);
    if (descriptor != null) {
      // total 已知且 Range 不可满足：按 HTTP 语义回 416，不打扰上游
      final total = descriptor.totalSize;
      if (total != null && range.resolve(total) == null) {
        await _sendUnsatisfiable(request, total);
        return true;
      }
      final accelerator = this.accelerator;
      AcceleratedResponse? accelerated;
      if (accelerator != null) {
        try {
          accelerated = await accelerator.serve(descriptor, range);
        } catch (_) {
          // 仍可从已过滤的候选节点取回播放器请求的区间。
        }
      }
      await _serveRange(
        request,
        parsed.token,
        descriptor,
        range,
        rawRange!,
        accelerated,
      );
      return true;
    }
    return _passthrough(request, parsed.url, rawRange: rawRange);
  }

  /// 首块到达才提交 206。加速失败或直连中断时，保持播放器的同一个响应，
  /// 从已写出的下一字节继续；不能把整文件、错误区间或其他版本拼进来。
  Future<void> _serveRange(
    HttpRequest request,
    String token,
    MediaDescriptor descriptor,
    RangeRequest range,
    String rawRange,
    AcceleratedResponse? accelerated,
  ) async {
    final response = request.response;
    var total = descriptor.totalSize;
    int? delivered;
    late int last;
    var forwarded = false;
    var disconnected = false;
    StreamIterator<List<int>>? reader;
    void cancelReader() {
      disconnected = true;
      unawaited(reader?.cancel());
    }

    unawaited(
      response.done.then<void>(
        (_) => cancelReader(),
        onError: (Object _) => cancelReader(),
      ),
    );

    Future<bool> relay(AcceleratedResponse source, String? contentType) async {
      final expected = range.resolve(source.total);
      if (expected == null ||
          (total != null && total != source.total) ||
          source.first != (delivered ?? expected.first) ||
          source.last != expected.last) {
        await source.stream.listen(null, onError: (Object _) {}).cancel();
        return false;
      }
      // StreamIterator 等待下一个块时才计时，播放器暂停导致的 flush 背压不计入。
      final chunks = reader = StreamIterator(
        source.stream.timeout(stallTimeout),
      );
      var pending = 0;
      var lastFlushAt = 0;
      try {
        while (!disconnected && await chunks.moveNext()) {
          final chunk = chunks.current;
          if (chunk.isEmpty) continue;
          final start = delivered ?? source.first;
          if (chunk.length > source.last - start + 1) return false;
          if (delivered == null) {
            total = source.total;
            last = source.last;
            response
              ..statusCode = HttpStatus.partialContent
              ..headers.set(
                HttpHeaders.contentRangeHeader,
                contentRangeHeader(source.first, source.last, source.total),
              )
              ..headers.set(HttpHeaders.acceptRangesHeader, 'bytes')
              ..headers.set(
                HttpHeaders.contentTypeHeader,
                contentType ?? 'application/octet-stream',
              )
              ..contentLength = source.last - source.first + 1;
          }
          response.add(chunk);
          delivered = start + chunk.length;
          pending += chunk.length;
          // 首块立即发给播放器。随后批量 flush，按实际交付量推进预取。
          final now = DateTime.now().millisecondsSinceEpoch;
          final complete = delivered == source.last + 1;
          if (complete || pending >= 256 * 1024 || now - lastFlushAt >= 16) {
            await response.flush();
            source.onConsumed?.call(delivered!);
            pending = 0;
            lastFlushAt = now;
          }
          if (complete) return true;
        }
      } on MediaIntegrityError {
        // 已知两个节点的内容不一致，已提交的响应不能拼接。
        return delivered != null;
      } catch (_) {
        // 上游断开或超时，下面尝试下一地址。
      } finally {
        await chunks.cancel();
        reader = null;
      }
      return false;
    }

    try {
      if (accelerated != null &&
          await relay(accelerated, descriptor.contentType)) {
        return;
      }
      // 镜像池可能有几十条地址。限制串行重试次数，避免失效签名拖住播放器。
      final urls = {
        descriptor.originalUrl,
        for (final c in descriptor.candidates) c.url,
      };
      for (final url in urls.take(4)) {
        if (disconnected || registry.lookup(token) == null) break;
        final next = delivered;
        final MediaHttpResponse upstream;
        try {
          upstream = await httpClient.fetch(
            url,
            rangeHeader: next == null ? rawRange : 'bytes=$next-$last',
          );
        } catch (_) {
          continue;
        }
        final status = upstream.statusCode;
        final part = parseContentRange(
          upstream.header(HttpHeaders.contentRangeHeader),
        );
        // 未写出任何数据时保留上游的合法 HTTP 语义。续传时绝不能追加 200 整文件。
        if (!disconnected &&
            next == null &&
            ((status == HttpStatus.requestedRangeNotSatisfiable &&
                    total == null) ||
                (status == HttpStatus.ok &&
                    range.first == 0 &&
                    range.last == null))) {
          forwarded = true;
          await _forward(request, upstream);
          return;
        }
        if (disconnected ||
            status != HttpStatus.partialContent ||
            part?.total == null) {
          await upstream.stream.listen(null, onError: (Object _) {}).cancel();
          continue;
        }
        final source = AcceleratedResponse(
          first: part!.start,
          last: part.end,
          total: part.total!,
          stream: upstream.stream,
        );
        if (await relay(
          source,
          upstream.header(HttpHeaders.contentTypeHeader),
        )) {
          return;
        }
      }
    } finally {
      if (!disconnected && !forwarded) {
        if (delivered == null) {
          await _sendStatus(request, HttpStatus.badGateway);
        } else {
          try {
            await response.close();
          } catch (_) {}
        }
      }
    }
  }

  /// 对原始 URL 的直接透传；返回前上游已取到响应头（响应已开始输出）。
  Future<bool> _passthrough(
    HttpRequest request,
    String url, {
    String? rawRange,
  }) async {
    final upstream = await httpClient.fetch(
      url,
      method: request.method,
      rangeHeader: rawRange,
    );
    return _forward(request, upstream);
  }

  Future<bool> _forward(HttpRequest request, MediaHttpResponse upstream) async {
    final response = request.response..statusCode = upstream.statusCode;
    for (final name in _passthroughHeaderNames) {
      for (final value in upstream.headerValues(name)) {
        response.headers.add(name, value);
      }
    }
    final lengthText = upstream.header(HttpHeaders.contentLengthHeader);
    final length = lengthText == null ? null : int.tryParse(lengthText);
    if (length != null && length >= 0) {
      // 固定长度输出，避免代理侧 chunked 重编码
      response.contentLength = length;
    }
    try {
      await response.addStream(upstream.stream);
    } catch (_) {
      // 播放器中断（mpv seek 即断开）或上游中断
    } finally {
      try {
        await response.close();
      } catch (_) {}
    }
    return true;
  }

  Future<void> _sendStatus(HttpRequest request, int status) async {
    final response = request.response
      ..statusCode = status
      ..contentLength = 0;
    await response.close();
  }

  Future<void> _sendUnsatisfiable(HttpRequest request, int total) async {
    final response = request.response
      ..statusCode = HttpStatus.requestedRangeNotSatisfiable
      ..headers.set(
        HttpHeaders.contentRangeHeader,
        unsatisfiableContentRange(total),
      )
      ..contentLength = 0;
    await response.close();
  }
}
