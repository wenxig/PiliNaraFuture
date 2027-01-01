import 'dart:async' show StreamSubscription, Timer;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/segments/presentation/details.dart';
import 'package:pilinarafuture/http/sponsor_block.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_model.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

mixin BlockConfigMixin {
  late final pgcSkipType = Pref.pgcSkipType;
  late final enablePgcSkip = pgcSkipType != SkipType.disable;
  late final enableSponsorBlock = Pref.enableSponsorBlock;
  late final enableBlock = enableSponsorBlock || enablePgcSkip;
  late final blockColor = Pref.blockColor;
  late final blockLimit = Pref.blockLimit * 1000;
  late final blockSettings = Pref.blockSettings;
  late final blockSkipWhenSeekIntoSegment = Pref.blockSkipWhenSeekIntoSegment;
  late final enableList = blockSettings
      .where((item) => item.second != SkipType.disable)
      .map((item) => item.first.name)
      .toSet();

  SkipType? _policy(SegmentType type) =>
      enableList.contains(type.name) ? blockSettings[type.index].second : null;

  Color _getColor(SegmentType segment) => blockColor[segment.index];
}

mixin BlockMixin {
  bool _segmentsClosed = false;
  static const int _baseCrossWindowMs = 1000;

  int? _lastPosMs;
  int? _pendingSkipRangeStartMs;
  int? _pendingSkipTargetMs;
  final Set<SegmentModel> _handledWhileInside = Set<SegmentModel>.identity();
  final Set<SegmentModel> _pendingSkipSegments = Set<SegmentModel>.identity();
  BlockConfigMixin get blockConfig;
  StreamSubscription<Duration>? _blockListener;
  StreamSubscription<Duration>? get blockListener => _blockListener;
  late final List<SegmentModel> _segmentList = <SegmentModel>[];
  List<SegmentModel> get segmentList => _segmentList;
  late final ListSignal<Segment> segmentProgressList = ListSignal(<Segment>[]);
  bool _segmentSourceIsBlock = false;

  Timer? _skipTimer;
  late final listKey = GlobalKey<AnimatedListState>();
  late final List<Object> listData = [];

  Signal<String>? get videoLabel => null;
  Player? get player;
  bool get autoPlay;
  int? get timeLength;
  bool get preInitPlayer;
  int get currPosInMilliseconds;
  bool get isFullScreen => false;
  bool get canAutoSkip => true;

  bool get isUgc;
  bool get isFileSource => false;
  late final isBlock = isUgc || !blockConfig.enablePgcSkip;

  int _segmentRevision = 0;
  Future<LoadingState<List<SegmentItemModel>>> fetchSegments(
    String bvid,
    int cid,
  ) => SponsorBlock.getSkipSegments(bvid: bvid, cid: cid);

  Future<void> querySponsorBlock({
    required String bvid,
    required int cid,
  }) async {
    if (_segmentsClosed) return;
    resetBlock();
    final revision = _segmentRevision;
    final result = await fetchSegments(bvid, cid);
    if (_segmentsClosed || revision != _segmentRevision) return;
    switch (result) {
      case Success<List<SegmentItemModel>>(:final response):
        await handleSBData(response);
      case Failure(:final code) when code != 404:
        if (kDebugMode) {
          result.toast();
        }
      default:
    }
  }

  void initSkip() {
    if (_segmentsClosed) return;
    final currentPlayer = player;
    if (_segmentList.isEmpty || currentPlayer == null) return;
    cancelBlockListener();
    // buffer 是无重放广播流，离线或已缓冲的视频可能不再发出 buffer 事件。
    _blockListener = currentPlayer.stream.position.listen((position) {
      if (!_segmentsClosed &&
          identical(player, currentPlayer) &&
          currentPlayer.state.duration > Duration.zero) {
        _onPosChanged(position);
      }
    });
  }

  void _onPosChanged(Duration position) {
    if (!canAutoSkip) return;
    final msPos = position.inMilliseconds;
    if (msPos == _lastPosMs) return;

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

    final durationMs = player?.state.duration.inMilliseconds ?? 0;
    final rate = math.max(1.0, player?.state.rate ?? 1.0);
    final maxStepMs = (_baseCrossWindowMs * rate).round();

    SegmentModel? trigger;
    List<SegmentModel>? manualTriggers;
    for (final item in _segmentList) {
      final start = item.segment.$1;
      final rawEnd = item.segment.$2;
      if (start == rawEnd) continue;
      final effectiveEnd = durationMs > 0
          ? math.min(rawEnd, durationMs)
          : rawEnd;
      if (start >= effectiveEnd) continue;

      final isInside = msPos >= start && msPos < effectiveEnd;
      if (!isInside) {
        _handledWhileInside.remove(item);
        if (item.skipType == SkipType.skipManually) {
          item.hasSkipped = false;
        }
        continue;
      }

      if (_handledWhileInside.contains(item) ||
          _pendingSkipSegments.contains(item)) {
        continue;
      }

      if (!_shouldTriggerOnPosition(item, prevPosMs, msPos, maxStepMs)) {
        continue;
      }

      switch (item.skipType) {
        case SkipType.alwaysSkip:
          if (trigger == null || start < trigger.segment.$1) {
            trigger = item;
          }
        case SkipType.skipOnce:
          if (!item.hasSkipped &&
              (trigger == null || start < trigger.segment.$1)) {
            trigger = item;
          }
        case SkipType.skipManually:
          if (!item.hasSkipped) {
            (manualTriggers ??= []).add(item);
          }
        default:
          break;
      }
    }

    if (trigger != null) {
      final (:targetMs, :merged) = _mergeAutoSkipSegments(trigger, durationMs);
      for (final seg in merged) {
        _handledWhileInside.add(seg);
        _pendingSkipSegments.add(seg);
        if (seg.skipType == SkipType.skipOnce) {
          seg.hasSkipped = true;
        }
      }
      _pendingSkipRangeStartMs = trigger.segment.$1;
      _pendingSkipTargetMs = targetMs;
      onSkip(
        trigger,
        userInitiated: false,
        targetMs: targetMs,
        mergedItems: merged,
      );
    } else if (manualTriggers != null) {
      for (final item in manualTriggers) {
        item.hasSkipped = true;
        _handledWhileInside.add(item);
        onAddItem(item);
      }
    }
  }

  bool _shouldTriggerOnPosition(
    SegmentModel item,
    int? prevPosMs,
    int msPos,
    int maxStepMs,
  ) {
    if (blockConfig.blockSkipWhenSeekIntoSegment) return true;
    final start = item.segment.$1;
    if (prevPosMs == null) {
      return msPos - start < 1000;
    }
    return prevPosMs < start && msPos - prevPosMs <= maxStepMs;
  }

  int _clampTargetMs(int targetMs, {int? durationMs}) {
    final effectiveDuration =
        durationMs ?? (player?.state.duration.inMilliseconds ?? 0);
    if (effectiveDuration > 0 && targetMs > effectiveDuration) {
      return effectiveDuration;
    }
    return targetMs < 0 ? 0 : targetMs;
  }

  ({int targetMs, List<SegmentModel> merged}) _mergeAutoSkipSegments(
    SegmentModel trigger,
    int durationMs,
  ) {
    final merged = <SegmentModel>[trigger];
    final seen = Set<SegmentModel>.identity()..add(trigger);
    int targetMs = trigger.segment.$2;
    bool expanded = true;
    while (expanded) {
      expanded = false;
      for (final seg in _segmentList) {
        if (seen.contains(seg) || seg.segment.isEq) continue;
        final canAuto = switch (seg.skipType) {
          SkipType.alwaysSkip => true,
          SkipType.skipOnce => !seg.hasSkipped,
          _ => false,
        };
        if (!canAuto) continue;
        if (seg.segment.$1 >= trigger.segment.$1 &&
            seg.segment.$1 <= targetMs) {
          seen.add(seg);
          merged.add(seg);
          if (seg.segment.$2 > targetMs) {
            targetMs = seg.segment.$2;
            expanded = true;
          }
        }
      }
    }
    return (
      targetMs: _clampTargetMs(targetMs, durationMs: durationMs),
      merged: merged,
    );
  }

  Future<void> handleSBData(
    List<SegmentItemModel> list, {
    bool? useBlockConfig,
    bool? isBlockSource,
  }) async {
    if (_segmentsClosed) return;
    if (list.isNotEmpty) {
      try {
        final effectiveIsBlock = isBlockSource ?? isBlock;
        final effectiveUseBlockConfig = useBlockConfig ?? effectiveIsBlock;
        final duration = list.first.videoDuration ?? timeLength;
        if (duration == null || !duration.isFinite || duration <= 0) return;
        _segmentSourceIsBlock = effectiveIsBlock;
        final config = effectiveUseBlockConfig ? blockConfig : null;
        final policy = config?._policy ?? (SegmentType _) => Pref.pgcSkipType;
        // A post response may repeat existing IDs. Anonymous course
        // markers have no server identity and must remain distinct.
        final seen = {
          for (final row in _segmentList)
            if (row.uuid.isNotEmpty) row.uuid,
        };
        final added = <SegmentModel>[];
        for (final item in list) {
          if (SegmentModel.tryFromItem(
                item,
                policy: policy,
                minimumMs: config?.blockLimit,
              )
              case final segment?) {
            if (segment.uuid.isEmpty || seen.add(segment.uuid)) {
              added.add(segment);
            }
          }
        }

        if (added.isEmpty) return;
        _segmentList.addAll(added);
        if (videoLabel case final videoLabel?) {
          // 非组内整片标签优先于组内标签（如 AIGC）展示，与插件展示优先级一致
          final fullSegments =
              _segmentList.where((e) => e.segment == const (0, 0)).toList()
                ..sort(
                  (a, b) => (a.segmentType.isGroup ? 1 : 0).compareTo(
                    b.segmentType.isGroup ? 1 : 0,
                  ),
                );
          final labels = <String>{
            for (final seg in fullSegments) seg.displayTitle,
          };
          videoLabel.value = labels.join('/');
        }

        segmentProgressList.addAll(
          added.map((e) {
            double start = (e.segment.$1 / duration).clamp(0.0, 1.0);
            double end = (e.segment.$2 / duration).clamp(0.0, 1.0);
            return Segment(
              start: start,
              end: end,
              color: blockConfig._getColor(e.segmentType),
            );
          }),
        );

        if (_blockListener == null && (autoPlay || preInitPlayer)) {
          initSkip();
        }
      } catch (e) {
        if (kDebugMode) debugPrint('failed to parse sponsorblock: $e');
      }
    }
  }

  void onAddItem(Object item) {
    if (_segmentsClosed || listData.contains(item)) return;
    listData.insert(0, item);
    listKey.currentState?.insertItem(0, duration: _promptMotion);
    _skipTimer ??= Timer.periodic(const Duration(seconds: 4), (_) {
      if (listData.isNotEmpty) {
        onRemoveItem(listData.last);
      }
    });
  }

  Duration get _promptMotion =>
      AppMotion.reduced ? Duration.zero : AppMotion.layout;

  void onRemoveItem(Object item) {
    if (_segmentsClosed) return;
    final index = listData.indexWhere(
      (candidate) => identical(candidate, item),
    );
    if (index < 0) return;
    listData.removeAt(index);
    if (listData.isEmpty) stopSkipTimer();
    listKey.currentState?.removeItem(
      index,
      (context, animation) => IgnorePointer(child: buildItem(item, animation)),
      duration: _promptMotion,
    );
  }

  Widget buildItem(Object item, Animation<double> animation) =>
      throw UnimplementedError();

  void stopSkipTimer() {
    if (_skipTimer != null) {
      _skipTimer!.cancel();
      _skipTimer = null;
    }
  }

  Future<void>? seekTo(Duration duration, {bool userInitiated = true});

  void _skipToast(
    SegmentModel item, {
    List<SegmentModel>? extraTracked,
  }) {
    if (autoPlay && Pref.blockToast) {
      _showBlockToast(
        tr('pages.sponsor_block.block_mixin.showblocktoast_878e3757', [
          item.shortTitle,
        ]),
      );
    }
    if (_segmentSourceIsBlock && Pref.blockTrack) {
      if (extraTracked != null && extraTracked.isNotEmpty) {
        for (final seg in extraTracked) {
          if (seg.uuid.isNotEmpty) {
            SponsorBlock.viewedVideoSponsorTime(seg.uuid);
          }
        }
      } else if (item.uuid.isNotEmpty) {
        SponsorBlock.viewedVideoSponsorTime(item.uuid);
      }
    }
  }

  Future<void> onSkip(
    SegmentModel item, {
    bool isSkip = true,
    bool userInitiated = true,
    int? targetMs,
    List<SegmentModel>? mergedItems,
  }) async {
    final revision = _segmentRevision;
    try {
      final seekTargetMs = _clampTargetMs(targetMs ?? item.segment.$2);
      await seekTo(
        Duration(milliseconds: seekTargetMs),
        userInitiated: userInitiated,
      );
      if (_segmentsClosed || revision != _segmentRevision) return;
      if (isSkip) {
        _skipToast(item, extraTracked: mergedItems);
      } else {
        _showBlockToast(
          tr('pages.sponsor_block.block_mixin.showblocktoast_03b96c30', [
            item.shortTitle,
          ]),
        );
      }
    } catch (e) {
      if (_segmentsClosed || revision != _segmentRevision) return;
      if (!userInitiated) {
        _clearPendingSkip();
      }
      if (kDebugMode) debugPrint('failed to skip: $e');
      if (isSkip) {
        _showBlockToast(
          tr('pages.sponsor_block.block_mixin.showblocktoast_8cd5b161', [
            item.shortTitle,
          ]),
        );
      } else {
        _showBlockToast(
          tr('pages.sponsor_block.block_mixin.showblocktoast_eda742d0'),
        );
      }
    }
  }

  void _showBlockToast(String msg) {
    SmartDialog.showToast(
      msg,
      alignment: isFullScreen ? const Alignment(0, 0.7) : null,
    );
  }

  Future<void> showSBDetail(BuildContext context) => showSegmentDetails(
    context,
    items: List.unmodifiable(_segmentList),
    canVote: _segmentSourceIsBlock,
    active: (item) => !_segmentsClosed && _segmentList.contains(item),
    color: blockConfig._getColor,
    jump: (item) => onSkip(item, isSkip: item.skipType != SkipType.showOnly),
    vote: SponsorBlock.voteOnSponsorTime,
  );

  void _clearPendingSkip() {
    _pendingSkipRangeStartMs = null;
    _pendingSkipTargetMs = null;
    _pendingSkipSegments.clear();
  }

  void _resetSkipTracking() {
    _lastPosMs = null;
    _clearPendingSkip();
    _handledWhileInside.clear();
  }

  void cancelBlockListener() {
    if (_blockListener != null) {
      _blockListener!.cancel();
      _blockListener = null;
    }
    _resetSkipTracking();
  }

  void resetBlock() {
    _segmentRevision++;
    cancelBlockListener();
    _segmentSourceIsBlock = false;
    videoLabel?.value = '';
    _segmentList.clear();
    segmentProgressList.clear();
  }

  Duration? getFirstSegment([int pos = 0]) {
    for (var i in _segmentList..sort()) {
      final (start, end) = i.segment;
      if (start == end) {
        continue;
      } else if (start - pos < 100) {
        if (switch (i.skipType) {
          .alwaysSkip => true,
          .skipOnce => !i.hasSkipped,
          _ => false,
        }) {
          _skipToast(i);
          i.hasSkipped = true;
          pos = math.max(pos, i.segment.$2);
        }
      } else {
        break;
      }
    }
    if (pos != 0) {
      return Duration(milliseconds: pos);
    }
    return null;
  }

  void closeSegments() {
    if (_segmentsClosed) return;
    _segmentsClosed = true;
    stopSkipTimer();
    resetBlock();
  }
}
