import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/cdn_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/storage/boxes.dart';

/// Stable on-disk representations from older releases. A field in a legacy
/// line is subject to the same allow list as a freshly recorded field.
enum PlaybackNotice {
  request('请求播放地址 · @', [.video]),
  requestFailed('请求播放地址异常 · @ ms', [.ms]),
  addressReady('播放地址已获取 · @ ms', [.ms]),
  addressFailed('播放地址获取失败 · @ ms', [.ms]),
  open('打开媒体 · @ · CDN 策略 @ · 备用 @ 条', [.video, .cdn, .count]),
  opened('媒体打开调用完成 · @ ms', [.ms]),
  openFailed('播放器打开媒体异常'),
  exhausted('备用播放地址已用尽'),
  backup('切换备用 CDN · @/@', [.ordinal, .count]),
  retry('重试当前 CDN'),
  retryFailed('重新打开媒体失败'),
  backupFailed('备用 CDN 打开失败'),
  progress('检测到播放进度推进 · 开始播放后 @ ms', [.ms]),
  buffering('开始缓冲'),
  buffered('缓冲结束 · @ ms', [.ms]),
  play('请求开始播放'),
  tlsHandshake('播放器错误 · TLS 握手中断 (-0x7280)'),
  tls('播放器错误 · TLS 错误'),
  tcp('播放器错误 · TCP 读取失败'),
  codec('播放器错误 · 解码器打开失败'),
  source('播放器错误 · 媒体地址打开失败'),
  other('播放器错误 · 其他播放器错误'),
  roamingAndroid('开始漫游解析 · @ · 安卓', [.area]),
  roamingWeb('开始漫游解析 · @ · 网页', [.area]),
  roamingReady('漫游解析成功 · @ · @ ms', [.area, .ms]),
  roamingFailed('漫游解析失败 · @ · @ ms', [.area, .ms]),
  fallback('开始漫游解析 · 网页备用服务'),
  fallbackReady('网页备用解析成功 · @ ms', [.ms]),
  fallbackFailed('网页备用解析失败 · @ ms', [.ms]),
  response('解析响应 · 状态码 @', [.code]),
  missingCode('解析响应 · 状态码 缺失'),
  connection('解析网络错误 · @', [.network]),
  http('解析 HTTP 错误 · @', [.code]),
  redacted('旧版诊断内容已隐藏');

  const PlaybackNotice(this._template, [this._slots = const []]);
  final String _template;
  final List<_Slot> _slots;
}

enum _Slot {
  ms,
  ordinal,
  count,
  code,
  video,
  cdn,
  network,
  area;

  bool accepts(String input) => switch (this) {
    ms || ordinal || count => _unsigned.hasMatch(input),
    code => _signed.hasMatch(input),
    video => _video.contains(input),
    cdn => input == '自定义' || _cdn.contains(input),
    network => _network.contains(input),
    area => _regions.contains(input),
  };

  static final _video = VideoType.values.map((e) => e.name).toSet();
  static final _cdn = CDNService.values.map((e) => e.name).toSet();
  static final _network = DioExceptionType.values.map((e) => e.name).toSet();
  static final _unsigned = RegExp(r'^[0-9]{1,12}$');
  static final _signed = RegExp(r'^-?[0-9]{1,10}$');
  static const _regions = {'tw', 'hk', 'cn', 'th', 'other'};
}

final class PlaybackLine {
  PlaybackLine._(this.time, this.notice, this._args);
  final String time;
  final PlaybackNotice notice;
  final List<String> _args;

  static final _legacy = [
    for (final kind in PlaybackNotice.values)
      (kind, _legacyPattern(kind._template)),
  ];

  static RegExp _legacyPattern(String template) {
    final body = template.split('@').map(RegExp.escape).join(r'([^ ·/]{1,48})');
    return RegExp('^$body\$');
  }

  factory PlaybackLine.fromStorage(String line) {
    final split = line.indexOf('  ');
    final date = split > 0 && split <= 32
        ? DateTime.tryParse(line.substring(0, split))
        : null;
    final time = date?.toIso8601String() ?? '-';
    if (date != null && line.length <= 240) {
      final message = line.substring(split + 2);
      for (final (kind, pattern) in _legacy) {
        final match = pattern.firstMatch(message);
        if (match == null) continue;
        final fields = [for (int i = 1; i <= match.groupCount; i++) match[i]!];
        if (_valid(kind, fields)) return PlaybackLine._(time, kind, fields);
      }
    }
    return PlaybackLine._(time, .redacted, const []);
  }

  static bool _valid(PlaybackNotice kind, List<String> fields) {
    if (fields.length != kind._slots.length) return false;
    for (int i = 0; i < fields.length; i++) {
      if (!kind._slots[i].accepts(fields[i])) return false;
    }
    return true;
  }

  late final String storage = _serialize();
  String _serialize() {
    var i = 0;
    final text = notice._template.replaceAllMapped('@', (_) => _args[i++]);
    return '$time  $text';
  }

  String get text {
    final args = [
      for (final item in _args)
        switch (item) {
          '自定义' => tr('playback.log.custom'),
          'other' => tr('playback.log.unlisted'),
          _ => item,
        },
    ];
    final label = tr('playback.log.${notice.name}', args);
    return '$time  $label';
  }
}

/// One bounded in-memory queue. The list freezes only for readers or for a
/// scheduled snapshot. The application cache already coalesces disk writes.
final class PlaybackDiagnostics extends ChangeNotifier
    implements ValueListenable<List<PlaybackLine>> {
  PlaybackDiagnostics({required Object? saved, required this.store}) {
    if (saved is List) {
      for (final line
          in saved.skip(max(0, saved.length - limit)).whereType<String>()) {
        _lines.addLast(PlaybackLine.fromStorage(line));
      }
    }
  }

  static const limit = 200;
  final Future<void> Function(List<String>) store;
  final _lines = ListQueue<PlaybackLine>(limit);
  List<PlaybackLine>? _snapshot;
  bool _scheduled = false;
  int _revision = 0;

  @override
  List<PlaybackLine> get value =>
      _snapshot ??= List<PlaybackLine>.unmodifiable(_lines);

  void record(
    PlaybackNotice notice, {
    VideoType? video,
    CDNService? cdn,
    int? count,
    int? index,
    int? code,
    int? ms,
    DioExceptionType? network,
    String? area,
  }) {
    final args = [
      for (final slot in notice._slots)
        switch (slot) {
          _Slot.video => video?.name ?? '',
          _Slot.cdn => cdn?.name ?? '自定义',
          _Slot.area => _Slot._regions.contains(area) ? area! : 'other',
          _Slot.ms => ms.toString(),
          _Slot.ordinal => index.toString(),
          _Slot.count => count.toString(),
          _Slot.code => code.toString(),
          _Slot.network => network?.name ?? '',
        },
    ];
    final time = DateTime.now().toIso8601String();
    final line = PlaybackLine._valid(notice, args)
        ? PlaybackLine._(time, notice, args)
        : PlaybackLine._(time, .redacted, const []);
    if (_lines.length == limit) _lines.removeFirst();
    _lines.addLast(line);
    _snapshot = null;
    notifyListeners();
    if (_scheduled) return;
    _scheduled = true;
    scheduleMicrotask(_save);
  }

  Future<void> _save() async {
    if (!_scheduled) return;
    _scheduled = false;
    try {
      await store([for (final line in _lines) line.storage]);
    } catch (_) {
      // A diagnostics write must never interrupt playback.
    }
  }

  Future<void> clear() async {
    final revision = ++_revision;
    _scheduled = false;
    final before = value;
    _lines.clear();
    _snapshot = null;
    notifyListeners();
    try {
      await store(const []);
    } catch (_) {
      if (_revision == revision) {
        for (final line in before.reversed) {
          if (_lines.length == limit) break;
          _lines.addFirst(line);
        }
        _snapshot = null;
        notifyListeners();
      }
      rethrow;
    }
  }
}

const _key = 'playbackDiagnostics';
final playbackDiagnostics = PlaybackDiagnostics(
  saved: localBoxes.localCache.get(_key),
  store: (entries) => localBoxes.localCache.put(_key, entries),
);
