import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

final class DanmakuMergeSegmentOutput {
  const DanmakuMergeSegmentOutput({
    required this.merged,
    required this.deferredTail,
  });

  final List<DanmakuElem> merged;
  final List<DanmakuElem> deferredTail;
}
