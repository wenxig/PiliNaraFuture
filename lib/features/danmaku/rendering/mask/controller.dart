import 'dart:async' show Future, unawaited;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/features/danmaku/data/mask/parser.dart';
import 'package:pilinarafuture/features/danmaku/data/mask/source.dart';
import 'package:pilinarafuture/features/danmaku/rendering/mask/frame.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/dm_mask.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/settings/settings.dart';

final class DanmakuMaskController {
  DanmakuMaskController({
    MaskSource source = const MaskSource(),
    bool Function() enabledReader = _readEnabled,
  }) : _reader = source,
       _enabledReader = enabledReader,
       _enabled = enabledReader();

  final MaskSource _reader;
  final bool Function() _enabledReader;
  final ValueNotifier<DanmakuMaskFrame?> frame = ValueNotifier(null);

  final Map<int, WebMaskSegmentData> _segments = {};
  final Map<int, CancelToken> _segmentTokens = {};
  final Set<int> _failedSegments = {};

  DmMask? _source;
  WebMaskIndex? _index;
  CancelToken? _indexToken;
  bool _indexFailed = false;
  bool _enabled;
  bool _disposed = false;
  int _generation = 0;
  int _positionMs = 0;
  int? _currentSegment;
  int? _selectedSegment;
  int? _selectedFrame;

  bool get enabled => _enabled;
  bool get available => _source != null;

  void setSource(DmMask? source) {
    if (_disposed) return;
    if (_source?.cid == source?.cid && _source?.maskUrl == source?.maskUrl) {
      return;
    }
    _reset(keepSource: false);
    _source = source;
    if (_enabled && source != null) {
      unawaited(_ensurePosition());
    }
  }

  void setEnabled(bool value, int positionMs) {
    _applyEnabled(value, positionMs, persist: true);
  }

  void syncEnabledFromPreference(int positionMs) {
    _applyEnabled(_enabledReader(), positionMs, persist: false);
  }

  void _applyEnabled(
    bool value,
    int positionMs, {
    required bool persist,
  }) {
    if (_disposed) return;
    _positionMs = positionMs;
    if (_enabled == value) return;
    _enabled = value;
    if (persist) {
      unawaited(
        prefs.write(K.enableDanmakuMask.to(value)),
      );
    }
    if (value) {
      unawaited(_ensurePosition());
    } else {
      _reset(keepSource: true);
    }
  }

  void updatePosition(Duration position) {
    _positionMs = position.inMilliseconds;
    if (!_enabled || _source == null || _disposed) return;
    final index = _index;
    if (index == null) {
      if (_indexToken == null && !_indexFailed) unawaited(_ensurePosition());
      return;
    }
    _display(index);
  }

  /// A cache lookup is a segment transition, not every frame of a video.
  /// Seeking can revisit a prefetched or currently loading segment.
  void _display(WebMaskIndex index) {
    final number = index.segmentFor(_positionMs);
    final segment = _segments[number];
    if (_currentSegment != number) {
      _currentSegment = number;
      _cancelUnneededLoads(number);
      if (!_failedSegments.contains(number)) {
        appPerformance.recordCache(
          .maskSegment,
          segment != null
              ? .hit
              : _segmentTokens.containsKey(number)
              ? .shared
              : .miss,
        );
      }
      if (segment == null) {
        _clearFrame();
        _request(number, _generation);
        return;
      }
    }
    if (segment == null) return;
    _selectFrame(number, segment);
    _prefetchNextIfNeeded(number, _generation);
  }

  Future<void> _ensurePosition() async {
    if (!_enabled || _source == null || _disposed || _indexFailed) return;
    final generation = _generation;
    if (_indexToken != null) return;
    if (_index == null) {
      await appPerformance.measure(
        Operation.maskIndex,
        () => _readIndex(generation),
        classify: (outcome) => outcome,
      );
    }
    if (_isCurrent(generation) && _index != null) _display(_index!);
  }

  Future<Outcome> _readIndex(int generation) async {
    final source = _source;
    if (source == null) return .cancelled;
    final token = _indexToken = CancelToken();
    try {
      final index = await _reader.index(source.maskUrl, token);
      if (!_isCurrent(generation) || token.isCancelled) return .cancelled;
      _index = index;
      return .success;
    } catch (error) {
      if (!_isCurrent(generation) || token.isCancelled) return .cancelled;
      _indexFailed = true;
      _debugError('index', error);
      return .failed;
    } finally {
      if (identical(_indexToken, token)) _indexToken = null;
    }
  }

  void _request(int number, int generation) {
    if (!_isCurrent(generation) ||
        _segments.containsKey(number) ||
        _failedSegments.contains(number) ||
        _segmentTokens.containsKey(number)) {
      return;
    }
    unawaited(
      appPerformance.measure<Outcome>(
        Operation.maskSegment,
        () => _readSegment(number, generation),
        classify: (outcome) => outcome,
      ),
    );
  }

  Future<Outcome> _readSegment(int number, int generation) async {
    final source = _source;
    final index = _index;
    if (source == null || index == null) return .cancelled;
    final token = CancelToken();
    _segmentTokens[number] = token;
    try {
      final segment = await _reader.segment(
        source.maskUrl,
        index,
        number,
        token,
      );
      if (!_isCurrent(generation) || token.isCancelled) return .cancelled;
      _segments[number] = segment;
      _trimCache(_currentSegment ?? number);
      if (_currentSegment == number) {
        _selectFrame(number, segment);
        _prefetchNextIfNeeded(number, generation);
      }
      return .success;
    } catch (error) {
      if (!_isCurrent(generation) || token.isCancelled) return .cancelled;
      _failedSegments.add(number);
      if (_currentSegment == number) _clearFrame();
      _debugError('segment', error);
      return .failed;
    } finally {
      if (identical(_segmentTokens[number], token)) {
        _segmentTokens.remove(number);
      }
    }
  }

  static void _debugError(String phase, Object error) {
    if (kDebugMode) debugPrint('danmaku mask $phase: ${error.runtimeType}');
  }

  void _selectFrame(int segmentIndex, WebMaskSegmentData segment) {
    final frameIndex = segment.frameFor(_positionMs);
    if (_selectedSegment == segmentIndex && _selectedFrame == frameIndex) {
      return;
    }
    _selectedSegment = segmentIndex;
    _selectedFrame = frameIndex;
    if (frameIndex < 0) {
      frame.value = null;
      return;
    }
    frame.value = _buildFrame(segment.frames[frameIndex]);
  }

  DanmakuMaskFrame? _buildFrame(WebMaskFrameData data) {
    try {
      return appPerformance.measureSync(
        Operation.maskOutline,
        () => buildDanmakuMaskFrame(data),
      );
    } catch (error) {
      _debugError('parse path', error);
      return null;
    }
  }

  void _prefetchNextIfNeeded(int segmentIndex, int generation) {
    final index = _index;
    if (index != null &&
        segmentIndex + 1 < index.segments.length &&
        _positionMs >= index.segments[segmentIndex + 1].timeMs - 1000) {
      _request(segmentIndex + 1, generation);
    }
  }

  void _cancelUnneededLoads(int current) {
    for (final entry in _segmentTokens.entries.toList()) {
      if (entry.key != current && entry.key != current + 1) {
        entry.value.cancel();
        _segmentTokens.remove(entry.key);
      }
    }
  }

  void _trimCache(int current) {
    if (_segments.length <= 3) return;
    final keys = _segments.keys.toList()
      ..sort((a, b) => (a - current).abs().compareTo((b - current).abs()));
    for (final key in keys.skip(3)) {
      _segments.remove(key);
    }
  }

  bool _isCurrent(int generation) {
    return !_disposed && _enabled && generation == _generation;
  }

  void _clearFrame() {
    _selectedSegment = null;
    _selectedFrame = null;
    frame.value = null;
  }

  void _reset({required bool keepSource}) {
    _generation++;
    _indexToken?.cancel();
    _indexToken = null;
    for (final token in _segmentTokens.values) {
      token.cancel();
    }
    _segmentTokens.clear();
    _segments.clear();
    _failedSegments.clear();
    _currentSegment = null;
    _index = null;
    _indexFailed = false;
    if (!keepSource) _source = null;
    _clearFrame();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _reset(keepSource: false);
    frame.dispose();
  }

  static bool _readEnabled() => prefs.read(K.enableDanmakuMask);
}
