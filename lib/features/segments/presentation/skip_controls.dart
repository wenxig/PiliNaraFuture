import 'dart:async' show StreamSubscription, Timer;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/segments/application/policy.dart';
import 'package:pilinarafuture/features/segments/domain/timeline.dart';
import 'package:pilinarafuture/features/segments/presentation/details.dart';
import 'package:pilinarafuture/http/sponsor_block.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_model.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

mixin SegmentPlaybackMixin {
  bool _segmentsClosed = false;
  SegmentPolicy get blockConfig;
  final _timeline = SkipTimeline();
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
  bool get isBlock => isUgc || !blockConfig.enablePgcSkip;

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
    _timeline.replace(_segmentList);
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
    final state = player?.state;
    final action = _timeline.advance(
      position.inMilliseconds,
      durationMs: state?.duration.inMilliseconds ?? 0,
      speed: state?.rate ?? 1.0,
      allowSeek: blockConfig.blockSkipWhenSeekIntoSegment,
    );
    switch (action) {
      case SkipAhead(:final trigger, :final targetMs, :final merged):
        onSkip(
          trigger,
          userInitiated: false,
          targetMs: targetMs,
          mergedItems: merged,
        );
      case PromptSkip(:final items):
        for (final item in items) {
          onAddItem(item);
        }
      case null:
        break;
    }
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
        final policy =
            config?.skipFor ?? (SegmentType _) => blockConfig.pgcSkipType;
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
        if (_blockListener != null) _timeline.replace(_segmentList);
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
              color: blockConfig.colorFor(e.segmentType),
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
    if (autoPlay && prefs.read(K.blockToast)) {
      _showBlockToast(
        tr('pages.sponsor_block.block_mixin.showblocktoast_878e3757', [
          item.shortTitle,
        ]),
      );
    }
    if (_segmentSourceIsBlock && prefs.read(K.blockTrack)) {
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
      final seekTargetMs = clampSkipTarget(
        targetMs ?? item.segment.$2,
        player?.state.duration.inMilliseconds ?? 0,
      );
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
        _timeline.failed(mergedItems);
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
    color: blockConfig.colorFor,
    jump: (item) => onSkip(item, isSkip: item.skipType != SkipType.showOnly),
    vote: SponsorBlock.voteOnSponsorTime,
  );

  void cancelBlockListener() {
    if (_blockListener != null) {
      _blockListener!.cancel();
      _blockListener = null;
    }
    _timeline.reset();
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
    if (_blockListener == null) _timeline.replace(_segmentList);
    return _timeline.initialPosition(pos, _skipToast);
  }

  void closeSegments() {
    if (_segmentsClosed) return;
    _segmentsClosed = true;
    stopSkipTimer();
    resetBlock();
  }
}
