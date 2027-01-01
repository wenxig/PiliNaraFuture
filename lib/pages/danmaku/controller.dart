import 'dart:async' show unawaited;
import 'dart:collection';
import 'dart:math' show log;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/danmaku/application/scheduler.dart';
import 'package:pilinarafuture/features/danmaku/application/viewer.dart';
import 'package:pilinarafuture/features/danmaku/data/source.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/http/danmaku.dart';
import 'package:pilinarafuture/models/danmaku/segment.dart';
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
          _onDurationChanged,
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

  final Map<int, List<DanmakuElem>> _dmSegMap = HashMap();
  final Map<int, List<DanmakuElem>> _rawDmSegMap = HashMap();
  final Map<int, List<DanmakuElem>> _pendingTailSegMap = HashMap();
  late final _scheduler = DanmakuScheduler(
    read: (i) => _plPlayerController.segments.read(_cid, i),
    received: (i, response) async {
      if (response.state == 1) _plPlayerController.dmState.add(_cid);
      await _receive(i, response.elems);
    },
    missing: (i) {
      if (_mergeDanmaku && i > 0) unawaited(_mergeSegment(i - 1));
    },
    onError: Utils.reportError,
  );

  final Set<int> _receivedSeg = HashSet();
  late final Set<int> _earlyMergedSeg = HashSet();
  late final Set<int> _mergedSeg = HashSet();
  final Set<int> _mergingSeg = HashSet();
  EffectCleanup? _durationSubscription;
  int? _fileMaxSegment;
  bool _disposed = false;

  static const int _prefetchLeadMs = 30000;

  late final _workerOwnerId = DanmakuMergeWorkerClient.nextOwnerId();
  late final _mergeWorker = DanmakuMergeWorkerClient.shared(
    rootBundle.loadString,
  );

  int get _mergeWindowMs => Pref.mergeDanmakuWindowSeconds * 1000;

  DanmakuMergeConfig get _mergeConfig => DanmakuMergeConfig(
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
      _mergeWorker.cancelOwner(_workerOwnerId);
    }
    _dmSegMap.clear();
    _rawDmSegMap.clear();
    _pendingTailSegMap.clear();
    _receivedSeg.clear();
    _earlyMergedSeg.clear();
    _mergedSeg.clear();
    _mergingSeg.clear();
  }

  void scheduleInitialSegment(int index) {
    if (!_disposed && !_isFileSource) _scheduler.focus(index);
  }

  void _onDurationChanged(int durationSeconds) {
    if (_disposed || !_mergeDanmaku || durationSeconds <= 0) {
      return;
    }
    // If the final segment arrived before the player resolved video duration,
    // flush any deferred tail (or unmerged segment) now that _isLastSegment is
    // known.
    final candidates = <int>{
      ..._pendingTailSegMap.keys,
      ..._rawDmSegMap.keys,
    };
    for (final seg in candidates) {
      if (!_mergedSeg.contains(seg) && _isLastSegment(seg)) {
        unawaited(_mergeSegment(seg));
      }
    }
  }

  Future<void> _receive(
    int segmentIndex,
    List<DanmakuElem> original,
  ) async {
    if (_disposed) {
      return;
    }
    final elems = viewerDanmaku(original, _sender);
    if (!_mergeDanmaku) {
      if (elems.isNotEmpty) {
        _storeDanmaku(elems);
      }
      return;
    }

    // 空段也必须入表并标记已到达：它是"后继段已就绪"的信号，否则前一段
    // 尾窗会永远等不到合并时机（如 6 分零几秒的视频，尾段存在但没有弹幕）。
    _receivedSeg.add(segmentIndex);
    _rawDmSegMap[segmentIndex] = elems;
    await _tryMergeReadySegments(segmentIndex);
  }

  Future<void> _tryMergeReadySegments(int segmentIndex) async {
    if (segmentIndex > 0) {
      await _mergeSegment(segmentIndex - 1);
    }
    await _mergeSegment(segmentIndex);
  }

  bool _canFinalizeSegment(int segmentIndex) {
    if (_isFileSource) {
      return true;
    }
    return _isLastSegment(segmentIndex) ||
        _receivedSeg.contains(segmentIndex + 1) ||
        _scheduler.unavailable(segmentIndex + 1);
  }

  Future<void> _mergeSegment(int segmentIndex) async {
    if (_disposed ||
        _mergedSeg.contains(segmentIndex) ||
        _mergingSeg.contains(segmentIndex)) {
      return;
    }

    final earlyDone = _earlyMergedSeg.contains(segmentIndex);
    final canFinalize = _canFinalizeSegment(segmentIndex);

    if (earlyDone && !canFinalize) {
      // Phase 1 already displayed [0, segmentEnd - windowMs); wait for the
      // successor (or final-segment confirmation) to flush the small tail.
      return;
    }

    final List<DanmakuElem>? sourceElems = earlyDone
        ? _pendingTailSegMap[segmentIndex]
        : _rawDmSegMap[segmentIndex];
    if (sourceElems == null) {
      return;
    }
    if (sourceElems.isEmpty) {
      _pendingTailSegMap.remove(segmentIndex);
      _mergedSeg.add(segmentIndex);
      _cleanupRawSegmentsAround(segmentIndex);
      return;
    }

    final config = _mergeConfig;
    final windowMs = config.windowMs;
    final segmentEndMs = (segmentIndex + 1) * DanmakuSegment.milliseconds;
    // When the successor hasn't arrived yet, run Phase 1 immediately with
    // cutoffProgress = segmentEndMs - windowMs so the first ~340s display with
    // zero wait on the next segment.
    final int? cutoffProgress = (!earlyDone && !canFinalize)
        ? (segmentEndMs - windowMs > 0 ? segmentEndMs - windowMs : null)
        : null;

    if (!canFinalize && cutoffProgress == null) {
      if (kDebugMode) {
        debugPrint(
          '[DanmakuMerge] postpone segment=$segmentIndex waiting for next chunk',
        );
      }
      return;
    }

    List<DanmakuElem> nextSegmentPrefix = const <DanmakuElem>[];
    if (canFinalize) {
      final nextSegment = _rawDmSegMap[segmentIndex + 1];
      if (nextSegment != null && nextSegment.isNotEmpty) {
        var lastProgress = 0;
        for (final element in sourceElems) {
          if (element.progress > lastProgress) {
            lastProgress = element.progress;
          }
        }
        final limit = lastProgress + windowMs;
        nextSegmentPrefix = nextSegment
            .where((element) => element.progress < limit)
            .toList(growable: false);
      }
    }

    _mergingSeg.add(segmentIndex);
    var shouldFollowUpFinalize = false;
    try {
      if (kDebugMode) {
        debugPrint(
          '[DanmakuMerge] start segment=$segmentIndex phase=${earlyDone ? 2 : (cutoffProgress != null ? 1 : 0)} '
          'current=${sourceElems.length} nextPrefix=${nextSegmentPrefix.length} '
          'cutoff=$cutoffProgress window=$windowMs '
          'maxDistance=${config.maxDistance} maxCosine=${config.maxCosine} '
          'usePinyin=${config.usePinyin}',
        );
      }
      final output = await _mergeWorker.mergeSegmentWithCutoff(
        segmentIndex: segmentIndex,
        config: config,
        currentSegment: sourceElems,
        nextSegmentPrefix: nextSegmentPrefix,
        cutoffProgress: cutoffProgress,
        ownerId: _workerOwnerId,
      );
      if (_disposed) {
        return;
      }
      if (kDebugMode) {
        debugPrint(
          '[DanmakuMerge] merged segment=$segmentIndex '
          'input=${sourceElems.length} output=${output.merged.length} '
          'deferredTail=${output.deferredTail.length}',
        );
      }

      if (output.merged.isNotEmpty) {
        _storeDanmaku(output.merged);
      }

      if (cutoffProgress != null && output.deferredTail.isNotEmpty) {
        _earlyMergedSeg.add(segmentIndex);
        _pendingTailSegMap[segmentIndex] = output.deferredTail;
        _cleanupRawSegmentsAround(segmentIndex);
        // If the successor arrived or duration resolved while Phase 1 was
        // running, chain directly into Phase 2 after releasing _mergingSeg.
        shouldFollowUpFinalize = _canFinalizeSegment(segmentIndex);
      } else {
        _pendingTailSegMap.remove(segmentIndex);
        _mergedSeg.add(segmentIndex);
        _cleanupRawSegmentsAround(segmentIndex);
      }
    } catch (e, s) {
      if (_disposed) {
        return;
      }
      Utils.reportError(e, s);
      if (kDebugMode) {
        debugPrint(
          '[DanmakuMerge] fallback segment=$segmentIndex error=$e',
        );
        debugPrintStack(stackTrace: s);
      }
      _pendingTailSegMap.remove(segmentIndex);
      _mergedSeg.add(segmentIndex);
      _storeDanmaku(sourceElems);
      _cleanupRawSegmentsAround(segmentIndex);
    } finally {
      _mergingSeg.remove(segmentIndex);
    }

    if (shouldFollowUpFinalize && !_disposed) {
      unawaited(_mergeSegment(segmentIndex));
    }
  }

  /// Releases raw segment arrays once neither the segment itself nor its
  /// predecessor (for boundary prefix lookahead) still needs them.
  void _cleanupRawSegmentsAround(int segmentIndex) {
    _tryReleaseRawSegment(segmentIndex);
    _tryReleaseRawSegment(segmentIndex + 1);
  }

  void _tryReleaseRawSegment(int index) {
    if (index < 0 || !_rawDmSegMap.containsKey(index)) {
      return;
    }
    final selfConsumed =
        _mergedSeg.contains(index) || _earlyMergedSeg.contains(index);
    final prevDone = index == 0 || _mergedSeg.contains(index - 1);
    if (selfConsumed && prevDone) {
      _rawDmSegMap.remove(index);
    }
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
      final pos = element.progress ~/ 100;
      (_dmSegMap[pos] ??= []).add(element);
    }
  }

  List<DanmakuElem>? getCurrentDanmaku(int progress) {
    final int segmentIndex = DanmakuSegment.indexAt(progress);
    if (_isFileSource) {
      initFileDmIfNeeded();
      if (_mergeDanmaku && _fileMaxSegment != null) {
        if (!_mergedSeg.contains(segmentIndex) &&
            _rawDmSegMap.containsKey(segmentIndex)) {
          unawaited(_mergeSegment(segmentIndex));
        }
        final nextSeg = segmentIndex + 1;
        if (nextSeg <= _fileMaxSegment! &&
            !_mergedSeg.contains(nextSeg) &&
            _rawDmSegMap.containsKey(nextSeg) &&
            _shouldPrefetchNextSegment(progress, segmentIndex)) {
          unawaited(_mergeSegment(nextSeg));
        }
      }
    } else {
      if (_mergeDanmaku) {
        // Guard against final segment resolving after download completed.
        if (!_mergedSeg.contains(segmentIndex) &&
            (_rawDmSegMap.containsKey(segmentIndex) ||
                _pendingTailSegMap.containsKey(segmentIndex)) &&
            _canFinalizeSegment(segmentIndex)) {
          unawaited(_mergeSegment(segmentIndex));
        }
      }
      _scheduler.focus(
        segmentIndex,
        prefetch: _shouldPrefetchNextSegment(progress, segmentIndex),
      );
    }

    final tick = progress ~/ 100;
    if (activeAccounts.main.isLogin && _lastLikeWindow != tick ~/ 50) {
      _lastLikeWindow = tick ~/ 50;
      unawaited(_loadLikeWindow(tick).catchError(Utils.reportError));
    }
    return _dmSegMap[tick];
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
      final elems = _dmSegMap[i];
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
        _prefetchLeadMs + (_mergeDanmaku ? _mergeWindowMs : 0);
  }

  int? get _maxSegmentIndex {
    if (_isFileSource) {
      return _fileMaxSegment;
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

      // Partition offline danmaku into 6-minute segments and merge the current
      // playback segment first instead of blocking on the whole video.
      var maxSeg = 0;
      for (final element in elems) {
        final seg = element.progress > 0
            ? DanmakuSegment.indexAt(element.progress)
            : 0;
        if (seg > maxSeg) {
          maxSeg = seg;
        }
        (_rawDmSegMap[seg] ??= <DanmakuElem>[]).add(element);
      }
      for (var s = 0; s <= maxSeg; s++) {
        _rawDmSegMap.putIfAbsent(s, () => const <DanmakuElem>[]);
        _receivedSeg.add(s);
      }
      _fileMaxSegment = maxSeg;

      final currentSeg = DanmakuSegment.indexAt(
        _plPlayerController.positionInMilliseconds.clamp(0, 0x7FFFFFFF),
      ).clamp(0, maxSeg);
      await _mergeSegment(currentSeg);
    } catch (e, s) {
      if (!_disposed) {
        Utils.reportError(e, s);
      }
    }
  }
}
