import 'dart:async' show unawaited;
import 'dart:math' show log;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/danmaku/application/merge_buffer.dart';
import 'package:pilinarafuture/features/danmaku/application/playhead.dart';
import 'package:pilinarafuture/features/danmaku/application/scheduler.dart';
import 'package:pilinarafuture/features/danmaku/application/viewer.dart';
import 'package:pilinarafuture/features/danmaku/data/source.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/http/danmaku.dart';
import 'package:pilinarafuture/models/danmaku/segment.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/playback/source.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/danmaku_merge/models.dart';
import 'package:pilinarafuture/utils/danmaku_merge/worker_client.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

// Page, fullscreen and PiP share the same in-flight request and original bytes.
class PlDanmakuController {
  PlDanmakuController(
    this._cid,
    this._plPlayerController,
    this._isFileSource,
  ) : _mergeDanmaku = Pref.mergeDanmaku {
    if (kDebugMode) {
      debugPrint(
        '[PlDanmakuController] create instance=${identityHashCode(this)} '
        'cid=$_cid fileSource=$_isFileSource merge=$_mergeDanmaku',
      );
    }
    if (_mergeDanmaku) {
      // Reuse the application-wide warm merge isolate; preload the pinyin
      // dictionary only when homophone matching is enabled.
      unawaited(
        _mergeWorker.warmUp(
          preloadPinyin:
              Pref.mergeDanmakuUsePinyin && Pref.mergeDanmakuMaxDistance > 0,
        ),
      );
      if (!_isFileSource) {
        _durationSubscription = _plPlayerController.duration.listenChanges(
          (seconds) {
            if (!_disposed && seconds > 0) _buffer.durationChanged();
          },
        );
      }
    }
  }

  final int _cid;
  final PlPlayerController _plPlayerController;
  final bool _mergeDanmaku;
  final bool _isFileSource;

  String? get _sender =>
      activeAccounts.main.isLogin ? _plPlayerController.midHash : null;

  final _head = DanmakuPlayhead<DanmakuElem>();
  late final DanmakuScheduler _scheduler = DanmakuScheduler(
    read: (i) => _plPlayerController.segments.read(_cid, i),
    received: (i, response) async {
      if (response.state == 1) _plPlayerController.dmState.add(_cid);
      final items = viewerDanmaku(response.elems, _sender);
      if (_mergeDanmaku) {
        await _buffer.receive(i, items);
      } else if (items.isNotEmpty) {
        _storeDanmaku(items);
      }
    },
    missing: (i) {
      if (_mergeDanmaku && i > 0) unawaited(_buffer.process(i - 1));
    },
    onError: Utils.reportError,
  );

  late final _buffer = DanmakuMergeBuffer(
    windowMs: _mergeConfig.windowMs,
    terminal: (i) => _isLastSegment(i) || _scheduler.unavailable(i + 1),
    publish: _storeDanmaku,
    onError: Utils.reportError,
    merge: (i, items, next, cutoff) async {
      final span = appPerformance.begin(Operation.danmakuMerge);
      try {
        final output = await _mergeWorker.mergeSegmentWithCutoff(
          segmentIndex: i,
          config: _mergeConfig,
          currentSegment: items,
          nextSegmentPrefix: next,
          cutoffProgress: cutoff,
          ownerId: _workerOwnerId,
        );
        span?.end(_disposed ? Outcome.cancelled : Outcome.success);
        return output;
      } catch (_) {
        span?.end(_disposed ? Outcome.cancelled : Outcome.failed);
        rethrow;
      }
    },
  );
  EffectCleanup? _durationSubscription;
  bool _disposed = false;

  static const int _prefetchLeadMs = 30000;

  late final _workerOwnerId = DanmakuMergeWorkerClient.nextOwnerId();
  late final _mergeWorker = DanmakuMergeWorkerClient.shared(
    rootBundle.loadString,
  );

  int get _mergeWindowMs => Pref.mergeDanmakuWindowSeconds * 1000;

  late final _mergeConfig = DanmakuMergeConfig(
    enabled: _mergeDanmaku,
    windowMs: _mergeWindowMs,
    maxDistance: Pref.mergeDanmakuMaxDistance,
    maxCosine: Pref.mergeDanmakuMaxCosine,
    representativePercent: Pref.mergeDanmakuRepresentativePercent,
    usePinyin: Pref.mergeDanmakuUsePinyin,
    crossMode: Pref.mergeDanmakuCrossMode,
    skipSubtitle: Pref.mergeDanmakuSkipSubtitle,
    skipAdvanced: Pref.mergeDanmakuSkipAdvanced,
    skipBottom: Pref.mergeDanmakuSkipBottom,
  );

  void dispose() {
    if (_disposed) return;
    if (!_isFileSource) _scheduler.close();
    _disposed = true;
    _durationSubscription?.call();
    _durationSubscription = null;
    if (_mergeDanmaku) {
      _buffer.close();
      _mergeWorker.cancelOwner(_workerOwnerId);
    }
    _head.clear();
  }

  void scheduleInitialSegment(int index) {
    if (!_disposed && !_isFileSource) _scheduler.focus(index);
  }

  double fontScaleFor(int count) {
    if (count <= 1 ||
        !Pref.danmakuEnlarge ||
        count <= Pref.danmakuEnlargeThreshold) {
      return 1;
    }
    // Preserve Pakku's rounded 15px baseline without overwriting the source size.
    final rate = log(count) / log(Pref.danmakuEnlargeLogBase.toDouble());
    return (15 * rate).round() / 15;
  }

  void _storeDanmaku(List<DanmakuElem> elems) {
    _lastLikeWindow = null;

    for (final element in elems) {
      _head.add(element.progress, element);
    }
  }

  void suspend() => _head.reset();

  List<DanmakuElem>? getCurrentDanmaku(int progress) {
    final range = _head.advance(
      progress,
      revision: _plPlayerController.danmakuRevision,
      rate: _plPlayerController.playbackSpeed,
    );
    if (range == null) return null;
    final int segmentIndex = DanmakuSegment.indexAt(progress);
    if (_isFileSource) {
      initFileDmIfNeeded();
      if (_mergeDanmaku) {
        _buffer.focusFile(
          segmentIndex,
          prefetch: _shouldPrefetchNextSegment(progress, segmentIndex),
        );
      }
    } else {
      _scheduler.focus(
        segmentIndex,
        prefetch: _shouldPrefetchNextSegment(progress, segmentIndex),
      );
    }

    final tick = range.last;
    if (activeAccounts.main.isLogin && _lastLikeWindow != tick ~/ 50) {
      _lastLikeWindow = tick ~/ 50;
      unawaited(_loadLikeWindow(tick).catchError(Utils.reportError));
    }
    return _head.read(range);
  }

  VideoDanmaku metadataFor(DanmakuElem e) => _plPlayerController.videoDanmaku(
    _cid,
    e.id.toInt(),
    e.midHash,
    like: e.likeCount.toInt(),
    isHot: (e.attr & 4) != 0, // DMAttrHighLike, bit 2
  );

  int? _lastLikeWindow;
  final _pendingLikes = <VideoDanmaku>{};

  // Look ahead ten seconds, so seeking doesn't fetch stats for skipped segments.
  Future<void> _loadLikeWindow(int tick) async {
    final account = activeAccounts.main;
    final items = <VideoDanmaku>[];
    for (var i = tick; i < tick + 100; i++) {
      final elems = _head.at(i);
      if (elems == null) continue;
      for (final e in elems) {
        final item = metadataFor(e);
        if (item.id > 0 && !item.hasLikeStats && _pendingLikes.add(item)) {
          items.add(item);
        }
      }
    }
    try {
      for (var offset = 0; offset < items.length; offset += 50) {
        if (_disposed || account != activeAccounts.main) return;
        final batch = items.skip(offset).take(50);
        final stats = await DanmakuHttp.likeStats(_cid, batch.map((e) => e.id));
        if (_disposed || account != activeAccounts.main) return;
        for (final item in batch) {
          final stat = stats[item.id];
          if (!item.hasLikeStats && stat != null) {
            item.setLike(stat.liked, stat.count);
          }
        }
      }
    } finally {
      _pendingLikes.removeAll(items);
    }
  }

  bool _shouldPrefetchNextSegment(int progress, int segmentIndex) {
    final maxSegmentIndex = _maxSegmentIndex;
    if (maxSegmentIndex == null) {
      return false;
    }
    if (segmentIndex + 1 > maxSegmentIndex) {
      return false;
    }
    final currentSegmentEndMs =
        (segmentIndex + 1) * DanmakuSegment.milliseconds;
    return currentSegmentEndMs - progress <=
        _prefetchLeadMs + (_mergeDanmaku ? _mergeConfig.windowMs : 0);
  }

  int? get _maxSegmentIndex {
    if (_isFileSource) {
      return _mergeDanmaku ? _buffer.fileLast : null;
    }
    final totalDurationMs = _plPlayerController.duration.value * 1000;
    if (totalDurationMs <= 0) {
      return null;
    }
    return DanmakuSegment.count(totalDurationMs) - 1;
  }

  bool _isLastSegment(int segmentIndex) {
    final maxSegmentIndex = _maxSegmentIndex;
    return maxSegmentIndex != null && segmentIndex >= maxSegmentIndex;
  }

  bool _fileDmLoaded = false;

  void initFileDmIfNeeded() {
    if (_fileDmLoaded) return;
    _fileDmLoaded = true;
    _initFileDm();
  }

  @pragma('vm:notify-debugger-on-exception')
  Future<void> _initFileDm() async {
    try {
      final original = await readLocalDanmaku(
        _plPlayerController.dataSource as FileSource,
      );
      if (_disposed || original.isEmpty) return;
      final elems = viewerDanmaku(original, _sender);
      if (!_mergeDanmaku) {
        _storeDanmaku(elems);
        return;
      }

      await _buffer.loadFile(elems, _plPlayerController.positionInMilliseconds);
    } catch (e, s) {
      if (!_disposed) {
        Utils.reportError(e, s);
      }
    }
  }
}
