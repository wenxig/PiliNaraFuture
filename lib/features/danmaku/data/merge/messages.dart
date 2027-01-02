import 'dart:isolate';
import 'dart:typed_data';

import 'package:pilinarafuture/features/danmaku/domain/merge/models.dart';

sealed class MergeRequest {
  const MergeRequest();
}

final class LoadDictionary extends MergeRequest {
  const LoadDictionary(this.content);
  final String content;
}

/// The two isolates share Dart code, so immutable config and strings can be
/// sent directly. Pack all numeric columns into one buffer per direction.
final class MergeTask extends MergeRequest {
  MergeTask(this.config, DanmakuColumnarInput input, this.cutoff)
    : _columns = TransferableTypedData.fromList([
        input.progresses,
        input.modes,
        input.flags,
      ]),
      _current = input.currentCount,
      _contents = input.contents;

  final DanmakuMergeConfig config;
  final int? cutoff;
  final TransferableTypedData _columns;
  final int _current;
  final List<String> _contents;

  DanmakuColumnarInput unpack() {
    final bytes = _columns.materialize();
    final count = _contents.length;
    final start = count * Int32List.bytesPerElement;
    return DanmakuColumnarInput(
      currentCount: _current,
      progresses: bytes.asInt32List(0, count),
      modes: bytes.asUint8List(start, count),
      flags: bytes.asUint8List(start + count, count),
      contents: _contents,
    );
  }
}

sealed class MergeReply {
  const MergeReply();
}

final class DictionaryReady extends MergeReply {
  const DictionaryReady();
}

final class MergeFailed extends MergeReply {
  const MergeFailed();
}

final class MergedColumns extends MergeReply {
  MergedColumns(DanmakuColumnarResult result)
    : _columns = TransferableTypedData.fromList([
        result.repIndices,
        result.counts,
        result.tailIndices,
      ]),
      _overrides = result.overrideContents;

  final TransferableTypedData _columns;
  final List<String?> _overrides;

  DanmakuColumnarResult unpack() {
    final bytes = _columns.materialize();
    final count = _overrides.length;
    final width = count * Int32List.bytesPerElement;
    return DanmakuColumnarResult(
      repIndices: bytes.asInt32List(0, count),
      counts: bytes.asInt32List(width, count),
      overrideContents: _overrides,
      tailIndices: bytes.asInt32List(2 * width),
    );
  }
}
