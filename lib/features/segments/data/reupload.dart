import 'package:pilinarafuture/features/segments/application/drafts.dart';
import 'package:pilinarafuture/features/segments/application/reupload.dart';
import 'package:pilinarafuture/http/sponsor_block.dart';

Reupload sponsorReupload({
  required SegmentTarget target,
  required int milliseconds,
  required bool Function() current,
}) {
  final server = SponsorBlock.blockServer;
  return Reupload(
    active: () => current() && SponsorBlock.blockServer == server,
    lookup: () => SponsorBlock.getPortVideo(bvid: target.bvid, cid: target.cid),
    submit: (id) => SponsorBlock.postPortVideo(
      bvid: target.bvid,
      cid: target.cid,
      ytbId: id,
      videoDuration: (milliseconds / 1000).round(),
    ),
  );
}
