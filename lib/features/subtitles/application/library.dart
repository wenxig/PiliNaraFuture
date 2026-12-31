import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/subtitles.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle.dart';
import 'package:pilinarafuture/observability/performance.dart';

final class SubtitleAsset {
  const SubtitleAsset.file(this._value) : _inline = false, original = null;
  const SubtitleAsset.vtt(this._value, {this.original}) : _inline = true;

  final String _value;
  final bool _inline;
  final String? original;
  String get uri => _inline ? 'memory://$_value' : _value;
  Future<Uint8List> bytes() async =>
      _inline ? utf8.encode(_value) : File(_value).readAsBytes();
}

/// One video source owns one cache. Tracks use object identity because IDs,
/// language names and list positions can repeat after switching parts.
final class SubtitleLibrary {
  SubtitleLibrary({required this._body, required this._bytes});
  final Future<List?> Function(String, {CancelToken? cancelToken}) _body;
  final Future<Uint8List?> Function(String) _bytes;
  final _pending = InFlight<Subtitle, SubtitleAsset?>.identity();
  final _cache = Map<Subtitle, SubtitleAsset>.identity();
  CancelToken? _cancel;

  void clear() {
    _cancel?.cancel();
    _cancel = null;
    _pending.clear();
    _cache.clear();
  }

  void remember(Subtitle track, SubtitleAsset asset) => _cache[track] = asset;

  Future<SubtitleAsset> local(String path, String name) async {
    if (!SubtitleCodec.isJson(name)) return SubtitleAsset.file(path);
    final raw = await File(path).readAsBytes();
    return SubtitleAsset.vtt(
      await compute(SubtitleCodec.fromJson, raw),
      original: path,
    );
  }

  Future<SubtitleAsset?> resolve(Subtitle track) {
    if (_cache[track] case final cached?) return Future.value(cached);
    return _pending.run(track, () {
      final token = _cancel ??= CancelToken();
      return appPerformance.measure<SubtitleAsset?>(
        Operation.subtitle,
        () async {
          final SubtitleAsset asset;
          if (track is LocalSubtitle) {
            asset = await local(track.path, track.path);
          } else {
            final url = track.subtitleUrl;
            if (url == null || url.isEmpty) return null;
            final cues = await _body(url, cancelToken: token);
            if (token.isCancelled || cues == null) return null;
            asset = SubtitleAsset.vtt(
              await compute(SubtitleCodec.webVtt, cues),
            );
          }
          if (token.isCancelled) return null;
          return _cache[track] ??= asset;
        },
        classify: (asset) => token.isCancelled
            ? Outcome.cancelled
            : asset == null
            ? Outcome.failed
            : Outcome.success,
      );
    });
  }

  Future<Uint8List?> export(Subtitle track, SubtitleFormat format) async {
    if (format == SubtitleFormat.vtt) {
      final asset = await resolve(track);
      return asset?.bytes();
    }
    final original = track is LocalSubtitle
        ? track.path
        : _cache[track]?.original;
    final url = track.subtitleUrl;
    final json = original != null
        ? await File(original).readAsBytes()
        : url != null && url.isNotEmpty
        ? await _bytes(url)
        : null;
    if (json == null || format == SubtitleFormat.json) return json;
    return compute(SubtitleCodec.exportSrt, json);
  }
}
