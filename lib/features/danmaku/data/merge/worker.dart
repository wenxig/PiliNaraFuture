// Inspired by the existing danmaku merge pipeline.
// This file hosts the background isolate entry for merge tasks.

import 'dart:isolate';

import 'package:pilinarafuture/features/danmaku/data/merge/messages.dart';
import 'package:pilinarafuture/features/danmaku/domain/merge/clusterer.dart';
import 'package:pilinarafuture/features/danmaku/domain/merge/models.dart';
import 'package:pilinarafuture/features/danmaku/domain/merge/pinyin_encoder.dart';

const int _maxPreparedTextCacheEntries = 8192;
const int _evictBatchSize = 2048;

Future<void> danmakuMergeWorkerMain(SendPort replies) async {
  final requests = ReceivePort();
  replies.send(requests.sendPort);
  var pinyinEncoder = DanmakuPinyinEncoder.empty();
  var hasPinyinDict = false;
  // Bounded cache keyed by normalized text so variants differing only in
  // punctuation / width / spaces share one prepared entry without unbounded
  // memory growth across long videos or shared-worker reuse.
  final preparedTextCache = <String, DanmakuPreparedText>{};

  DanmakuPreparedText getPrepared(String normalized, int requiredMask) {
    final cached = preparedTextCache[normalized];
    if (cached != null && cached.hasFeatures(requiredMask)) {
      return cached;
    }
    final mergedMask = cached != null
        ? (cached.featureMask | requiredMask)
        : requiredMask;
    final prepared = DanmakuClusterer.prepareNormalizedText(
      normalized,
      hasPinyinDict ? pinyinEncoder : null,
      featureMask: mergedMask,
    );
    if (cached == null &&
        preparedTextCache.length >= _maxPreparedTextCacheEntries) {
      // Evict the oldest 25% in one amortized pass.
      final keysToRemove = preparedTextCache.keys
          .take(_evictBatchSize)
          .toList(growable: false);
      for (final key in keysToRemove) {
        preparedTextCache.remove(key);
      }
    }
    preparedTextCache[normalized] = prepared;
    return prepared;
  }

  try {
    await for (final message in requests) {
      if (message == null) break;
      try {
        switch (message as MergeRequest) {
          case LoadDictionary(:final content):
            if (!hasPinyinDict) {
              pinyinEncoder = DanmakuPinyinEncoder.withDictionaryContent(
                content,
              );
              preparedTextCache.clear();
              hasPinyinDict = true;
            }
            replies.send(const DictionaryReady());
          case MergeTask task:
            final clusterer = DanmakuClusterer(
              config: task.config,
              pinyinEncoder: pinyinEncoder,
              prepareNormalizedText: getPrepared,
            );
            final result = clusterer.mergeColumnar(
              input: task.unpack(),
              cutoffProgress: task.cutoff,
            );
            replies.send(MergedColumns(result));
        }
      } catch (_) {
        // Do not put user-supplied text or file paths into diagnostics.
        replies.send(const MergeFailed());
      }
    }
  } finally {
    requests.close();
  }
}
