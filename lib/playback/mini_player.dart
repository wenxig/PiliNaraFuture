/// Identifies a video or episode independently of the page displaying it.
typedef VideoIdentity = ({
  String videoType,
  String bvid,
  String cid,
  String epId,
  String seasonId,
});

VideoIdentity? identifyVideo({
  Object? videoType,
  Object? bvid,
  Object? cid,
  Object? epId,
  Object? seasonId,
}) {
  if (bvid == null &&
      cid == null &&
      epId == null &&
      seasonId == null &&
      videoType == null) {
    return null;
  }
  return (
    videoType: videoType?.toString() ?? '',
    bvid: bvid?.toString() ?? '',
    cid: cid?.toString() ?? '',
    epId: epId?.toString() ?? '',
    seasonId: seasonId?.toString() ?? '',
  );
}

VideoIdentity? videoFromArgs(Map args) => identifyVideo(
  videoType: args['videoType'],
  bvid: args['bvid'],
  cid: args['cid'],
  epId: args['epId'],
  seasonId: args['seasonId'],
);

enum MiniPlayerExit { restored, cancelled, preempted, closed }

abstract interface class MiniPlayerOwner {
  bool get verticalSource;
  void Function() retain();
  void enterMiniPlayer();
  void leaveMiniPlayer(MiniPlayerExit exit);
}

abstract interface class MiniPlayerSource implements MiniPlayerOwner {
  VideoIdentity? get videoIdentity;
}

abstract interface class LiveMiniPlayerSource implements MiniPlayerOwner {
  int get roomId;
}
