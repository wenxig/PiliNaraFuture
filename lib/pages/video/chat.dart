import 'package:pilinarafuture/features/chat/application/playback.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/pages/video/controller.dart';

final class DetailChat implements ChatPlayback {
  DetailChat(this.video);
  final VideoDetailController video;
  @override
  bool get active => video.ownsPlayback;
  @override
  int get aid => video.aid;
  @override
  String get bvid => video.bvid;
  @override
  int get cid => video.cid.value;
  @override
  int get durationSeconds => video.plPlayerController.duration.value;
  @override
  String? get subtitleUrl => video.subtitles
      .map((track) => track.subtitleUrl)
      .whereType<String>()
      .where((url) => url.isNotEmpty)
      .firstOrNull;
  bool get _hasParts => video.isUgc && !video.isFileSource;
  @override
  VideoDetailData? get details =>
      _hasParts ? video.ugcIntroCtr.videoDetail.value : null;
  @override
  Future<void> seek(Duration time) async {
    await video.plPlayerController.seekTo(time);
  }

  @override
  Future<bool> switchPart(Part part, Duration time) async =>
      _hasParts &&
      await video.ugcIntroCtr.onChangeEpisode(part, manual: true, seekTo: time);
}
