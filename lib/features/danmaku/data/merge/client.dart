import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:pilinarafuture/features/danmaku/data/merge/messages.dart';
import 'package:pilinarafuture/features/danmaku/data/merge/records.dart';
import 'package:pilinarafuture/features/danmaku/data/merge/worker.dart';
import 'package:pilinarafuture/features/danmaku/domain/merge/clusterer.dart';
import 'package:pilinarafuture/features/danmaku/domain/merge/models.dart';
import 'package:pilinarafuture/features/danmaku/domain/merge/pinyin_encoder.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/merge_output.dart';
import 'package:pilinarafuture/runtime/worker_channel.dart';

typedef PinyinDictionaryLoader = Future<String> Function(String);
typedef _Link = WorkerChannel<MergeRequest, MergeReply>;

/// The client can be shared across sessions and windows. Keep queued work
/// on the caller until dispatch, so cancelled jobs never copy their columns.
final class DanmakuMergeWorkerClient {
  DanmakuMergeWorkerClient({required this.dictionaryLoader});

  static DanmakuMergeWorkerClient? _sharedInstance;
  static int _nextOwnerId = 1;
  static DanmakuMergeWorkerClient shared(
    PinyinDictionaryLoader dictionaryLoader,
  ) => _sharedInstance ??= DanmakuMergeWorkerClient(
    dictionaryLoader: dictionaryLoader,
  );
  static int nextOwnerId() => _nextOwnerId++;

  final PinyinDictionaryLoader dictionaryLoader;
  final _cancelled = <int>{};
  final _pending = <Completer<DanmakuMergeSegmentOutput>, int>{};
  _Session _session = _Session();

  Future<List<DanmakuElem>> mergeSegment({
    required int segmentIndex,
    required DanmakuMergeConfig config,
    required List<DanmakuElem> currentSegment,
    required List<DanmakuElem> nextSegmentPrefix,
    int ownerId = 0,
  }) async => (await mergeSegmentWithCutoff(
    segmentIndex: segmentIndex,
    config: config,
    currentSegment: currentSegment,
    nextSegmentPrefix: nextSegmentPrefix,
    ownerId: ownerId,
  )).merged;

  Future<DanmakuMergeSegmentOutput> mergeSegmentWithCutoff({
    required int segmentIndex,
    required DanmakuMergeConfig config,
    required List<DanmakuElem> currentSegment,
    required List<DanmakuElem> nextSegmentPrefix,
    int? cutoffProgress,
    int ownerId = 0,
  }) {
    if (!config.enabled || currentSegment.isEmpty) {
      return Future.value(
        DanmakuMergeSegmentOutput(
          merged: currentSegment,
          deferredTail: const [],
        ),
      );
    }
    if (_cancelled.contains(ownerId)) {
      return Future.error(StateError('Danmaku merge cancelled'));
    }

    final task = Completer<DanmakuMergeSegmentOutput>();
    _pending[task] = ownerId;
    final session = _session;
    unawaited(
      session.enqueue(() async {
        if (task.isCompleted) return;
        try {
          await session.prepare(
            dictionaryLoader,
            config.usePinyin && config.maxDistance > 0,
          );
          if (task.isCompleted) return;
          final records = MergeRecords(currentSegment, nextSegmentPrefix);
          final result = await session.merge(
            records.columns(),
            config,
            cutoffProgress,
          );
          if (!task.isCompleted) task.complete(records.resolve(result));
        } catch (error, stack) {
          if (!task.isCompleted) task.completeError(error, stack);
        } finally {
          _pending.remove(task);
        }
      }),
    );
    return task.future;
  }

  /// Startup failures are retried by the next real request.
  Future<void> warmUp({bool preloadPinyin = true}) {
    final session = _session;
    return session.enqueue(() async {
      try {
        await session.prepare(dictionaryLoader, preloadPinyin);
      } catch (_) {}
    });
  }

  void cancelOwner(int ownerId) {
    if (ownerId == 0) return;
    _cancelled.add(ownerId);
    if (_cancelled.length > 128) _cancelled.remove(_cancelled.first);
    _cancel(ownerId);
  }

  void _cancel(int? ownerId) {
    _pending.removeWhere((task, owner) {
      if (ownerId != null && owner != ownerId) return false;
      if (!task.isCompleted) {
        task.completeError(StateError('Danmaku merge cancelled'));
      }
      return true;
    });
  }

  Future<void> dispose() async {
    _session.stop();
    _session = _Session();
    _cancel(null);
    _cancelled.clear();
  }
}

/// One generation owns the ports and dictionary. A delayed dictionary read
/// may complete after disposal, but can never publish into another session.
final class _Session {
  static const _timeout = Duration(seconds: 60);
  Future<void> _tail = Future.value();
  _Link? _worker;
  bool _ready = false;
  bool _closed = false;
  DanmakuPinyinEncoder? _webEncoder;

  Future<void> enqueue(Future<void> Function() task) =>
      _tail = _tail.then((_) async {
        if (!_closed) await task();
      });

  Future<void> prepare(PinyinDictionaryLoader loader, bool pinyin) async {
    try {
      if (!kIsWeb && _worker == null) {
        final worker = _worker = _Link('danmaku-merge', danmakuMergeWorkerMain);
        await worker.start();
      }
      if (!pinyin || _ready || _closed) return;
      final data = await loader(DanmakuPinyinEncoder.assetPath)
          .timeout(_timeout);
      if (_closed) return;
      if (kIsWeb) {
        _webEncoder = DanmakuPinyinEncoder.withDictionaryContent(data);
      } else {
        final reply = await _worker!.request(
          LoadDictionary(data),
          timeout: _timeout,
        );
        if (reply is! DictionaryReady) {
          throw StateError('Dictionary unavailable');
        }
      }
      _ready = true;
    } catch (_) {
      _reset();
      rethrow;
    }
  }

  Future<DanmakuColumnarResult> merge(
    DanmakuColumnarInput input,
    DanmakuMergeConfig config,
    int? cutoff,
  ) async {
    if (kIsWeb) {
      return DanmakuClusterer(
        config: config,
        pinyinEncoder: _webEncoder ??= DanmakuPinyinEncoder.empty(),
      ).mergeColumnar(input: input, cutoffProgress: cutoff);
    }
    try {
      final reply = await _worker!.request(
        MergeTask(config, input, cutoff),
        timeout: _timeout,
      );
      if (reply is! MergedColumns) throw StateError('Merge failed');
      return reply.unpack();
    } catch (_) {
      _reset();
      rethrow;
    }
  }

  void _reset() {
    _worker?.abort();
    _worker = null;
    _webEncoder = null;
    _ready = false;
  }

  void stop() {
    _closed = true;
    _reset();
  }
}
