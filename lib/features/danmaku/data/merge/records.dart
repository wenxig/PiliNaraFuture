import 'dart:typed_data';

import 'package:pilinarafuture/features/danmaku/domain/merge/clusterer.dart';
import 'package:pilinarafuture/features/danmaku/domain/merge/models.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/merge_output.dart';

/// Keeps the complete records on the caller. Only merge-relevant columns
/// cross the worker boundary. The prefix belongs to the following segment.
final class MergeRecords {
  const MergeRecords(this.currentSegment, this.nextSegmentPrefix);

  final List<DanmakuElem> currentSegment;
  final List<DanmakuElem> nextSegmentPrefix;

  DanmakuColumnarInput columns() {
    final total = currentSegment.length + nextSegmentPrefix.length;
    final progresses = Int32List(total);
    final modes = Uint8List(total);
    final flags = Uint8List(total);
    final contents = List<String>.filled(total, '');
    void copy(List<DanmakuElem> items, int start) {
      for (var i = 0; i < items.length; i++) {
        final e = items[i];
        final row = start + i;
        progresses[row] = e.progress;
        modes[row] = e.mode;
        flags[row] =
            (e.isSelf ? DanmakuColumnarInput.flagIsSelf : 0) |
            (e.pool == 1 ? DanmakuColumnarInput.flagIsSubtitle : 0);
        contents[row] = e.content;
      }
    }

    copy(currentSegment, 0);
    copy(nextSegmentPrefix, currentSegment.length);
    return DanmakuColumnarInput(
      currentCount: currentSegment.length,
      progresses: progresses,
      modes: modes,
      flags: flags,
      contents: contents,
    );
  }

  DanmakuMergeSegmentOutput resolve(
    DanmakuColumnarResult result, {
    bool keepSingletons = true,
  }) {
    final curLen = currentSegment.length;
    final outLen = result.repIndices.length;
    final merged = List<DanmakuElem>.generate(outLen, (i) {
      final repIdx = result.repIndices[i];
      final source = repIdx < curLen
          ? currentSegment[repIdx]
          : nextSegmentPrefix[repIdx - curLen];
      final count = result.counts[i];
      final overrideContent = result.overrideContents[i];
      // Avoid deepCopy() for pass-through or unmerged singletons whose content
      // did not change. Both playback and archival treat them as read-only.
      if (count == 0 ||
          keepSingletons && count == 1 && overrideContent == null) {
        return source;
      }
      final copy = source.deepCopy()..count = count;
      if (overrideContent != null) {
        copy.content = overrideContent;
      }
      return copy;
    }, growable: false);

    final tailLen = result.tailIndices.length;
    final deferredTail = tailLen == 0
        ? const <DanmakuElem>[]
        : List<DanmakuElem>.generate(
            tailLen,
            (i) => currentSegment[result.tailIndices[i]],
            growable: false,
          );

    return DanmakuMergeSegmentOutput(
      merged: merged,
      deferredTail: deferredTail,
    );
  }
}

/// Standalone merges include the explicit count for single-item groups.
extension MergeSegment on DanmakuClusterer {
  List<DanmakuElem> mergeSegment({
    required List<DanmakuElem> currentSegment,
    required List<DanmakuElem> nextSegmentPrefix,
  }) {
    if (!config.enabled || currentSegment.isEmpty) return currentSegment;
    final source = MergeRecords(currentSegment, nextSegmentPrefix);
    return source
        .resolve(mergeColumnar(input: source.columns()), keepSingletons: false)
        .merged;
  }
}
