import 'dart:math' as math;

import 'package:collection/collection.dart';

import 'package:pilinarafuture/models/common/sponsor_block/segment_model.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';

sealed class SkipDecision {
  const SkipDecision();
}

final class SkipAhead extends SkipDecision {
  const SkipAhead(this.trigger, this.targetMs, this.merged);
  final SegmentModel trigger;
  final int targetMs;
  final List<SegmentModel> merged;
}

final class PromptSkip extends SkipDecision {
  const PromptSkip(this.items);
  final List<SegmentModel> items;
}

int clampSkipTarget(int targetMs, int durationMs) =>
    durationMs > 0 ? targetMs.clamp(0, durationMs) : math.max(0, targetMs);

bool _automatic(SegmentModel row) => switch (row.skipType) {
  .alwaysSkip => true,
  .skipOnce => !row.hasSkipped,
  _ => false,
};

/// Input positions are in media time, not wall time. Seek completion may
/// precede playback updates, and overlapping rows may arrive in any order.
final class SkipTimeline {
  static const int _baseCrossWindowMs = 1000;

  int? _lastPosMs;
  int? _pendingSkipRangeStartMs;
  int? _pendingSkipTargetMs;
  final Set<SegmentModel> _handledWhileInside = Set<SegmentModel>.identity();
  final Set<SegmentModel> _pendingSkipSegments = Set<SegmentModel>.identity();

  List<SegmentModel> _ordered = const [];
  List<SegmentModel>? _pendingRequest;

  void replace(List<SegmentModel> rows) {
    _ordered = (Set<SegmentModel>.identity()..addAll(rows)).toList(
      growable: false,
    );
    mergeSort(_ordered);
  }

  SkipDecision? advance(
    int msPos, {
    required int durationMs,
    required double speed,
    required bool allowSeek,
  }) {
    if (msPos == _lastPosMs) return null;

    int? prevPosMs = _lastPosMs;
    if (_pendingSkipTargetMs case final pendingTarget?) {
      final pendingStart = _pendingSkipRangeStartMs ?? 0;
      if (msPos >= pendingTarget) {
        // 自动跳过落地后，将 prevPosMs 对齐到目标点，避免 seek 轻微过冲时漏掉紧邻下一段
        prevPosMs = pendingTarget;
        _clearPendingSkip();
      } else if (msPos < pendingStart) {
        _clearPendingSkip();
      }
    }
    _lastPosMs = msPos;

    final rate = speed.isFinite ? math.max(1.0, speed) : 1.0;
    final maxStepMs = (_baseCrossWindowMs * rate).round();

    SegmentModel? trigger;
    List<SegmentModel>? manualTriggers;
    if (_handledWhileInside.isNotEmpty) {
      _handledWhileInside.removeWhere((item) {
        if (item.segment.contains(msPos) &&
            (durationMs <= 0 || msPos < durationMs)) {
          return false;
        }
        if (item.skipType == SkipType.skipManually) item.hasSkipped = false;
        return true;
      });
    }
    if (durationMs > 0 && msPos >= durationMs) return null;
    for (final item in _ordered) {
      final (start, end) = item.segment;
      if (start > msPos) break;
      if (end <= msPos ||
          _handledWhileInside.contains(item) ||
          _pendingSkipSegments.contains(item)) {
        continue;
      }
      if (!allowSeek && !_crossed(item, prevPosMs, msPos, maxStepMs)) continue;
      if (_automatic(item)) {
        trigger = item;
        break;
      }
      if (item.skipType == SkipType.skipManually && !item.hasSkipped) {
        (manualTriggers ??= []).add(item);
      }
    }

    if (trigger != null) {
      final merged = <SegmentModel>[trigger];
      var end = trigger.segment.$2;
      // Sorted once when the source changes. Even a reversed chain of
      // adjacent ranges needs only one pass and one seek.
      for (final row in _ordered) {
        final (start, stop) = row.segment;
        if (start > end) break;
        if (start < trigger.segment.$1 ||
            identical(row, trigger) ||
            start == stop ||
            !_automatic(row)) {
          continue;
        }
        merged.add(row);
        end = math.max(end, stop);
      }
      _handledWhileInside.addAll(merged);
      _pendingSkipSegments
        ..clear()
        ..addAll(merged);
      for (final row in merged) {
        if (row.skipType == SkipType.skipOnce) row.hasSkipped = true;
      }
      final target = clampSkipTarget(end, durationMs);
      _pendingSkipRangeStartMs = trigger.segment.$1;
      _pendingSkipTargetMs = target;
      _pendingRequest = merged;
      return SkipAhead(trigger, target, merged);
    }
    if (manualTriggers == null) return null;
    for (final item in manualTriggers) {
      item.hasSkipped = true;
      _handledWhileInside.add(item);
    }
    return PromptSkip(manualTriggers);
  }

  static bool _crossed(
    SegmentModel item,
    int? previous,
    int position,
    int maxStepMs,
  ) {
    final start = item.segment.$1;
    return previous == null
        ? position - start < _baseCrossWindowMs
        : previous < start && position - previous <= maxStepMs;
  }

  /// A failed seek can be retried on re-entry. A late failure must not
  /// roll back a newer seek or a successful landing already seen in the stream.
  void failed(List<SegmentModel>? request) {
    if (request == null || !identical(_pendingRequest, request)) return;
    for (final item in request) {
      if (item.skipType == SkipType.skipOnce) item.hasSkipped = false;
    }
    _clearPendingSkip();
  }

  Duration? initialPosition(int position, void Function(SegmentModel) skipped) {
    for (final item in _ordered) {
      final (start, end) = item.segment;
      if (start - position >= 100) break;
      if (start == end || !_automatic(item)) continue;
      skipped(item);
      item.hasSkipped = true;
      position = math.max(position, end);
    }
    return position == 0 ? null : Duration(milliseconds: position);
  }

  void _clearPendingSkip() {
    _pendingSkipRangeStartMs = null;
    _pendingSkipTargetMs = null;
    _pendingSkipSegments.clear();
    _pendingRequest = null;
  }

  void reset() {
    _ordered = const [];
    _lastPosMs = null;
    _clearPendingSkip();
    for (final item in _handledWhileInside) {
      if (item.skipType == SkipType.skipManually) item.hasSkipped = false;
    }
    _handledWhileInside.clear();
  }
}
