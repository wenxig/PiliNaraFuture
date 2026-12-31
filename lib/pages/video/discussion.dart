import 'package:flutter/widgets.dart' show GlobalKey;

import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/features/replies/presentation/video.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/video/controller.dart';

final class DetailDiscussion extends VideoDiscussion {
  DetailDiscussion(this.video);
  final VideoDetailController video;
  @override
  int get aid => video.aid;
  @override
  VideoType get videoType => video.videoType;
  @override
  int get subject => videoType == VideoType.pugv ? video.epId! : aid;
  @override
  bool get nested => video.scrollKey.currentContext != null;
  @override
  GlobalKey<MiniScaffoldState> get sheetKey => video.childKey;
  @override
  MentionItem? get mentionItem => !video.isClosed && video.isUgc
      ? video.ugcIntroCtr.videoDetail.value.owner?.mentionItem
      : null;
  (int, int, ReplyPlayback)? _playback;

  @override
  ReplyPlayback? get playback {
    if (video.isClosed) return null;
    final current = video.aid;
    final part = video.cid.peek();
    final cached = _playback;
    if (cached != null && cached.$1 == current && cached.$2 == part) {
      return cached.$3;
    }
    final controls = ReplyPlayback(
      active: () =>
          !video.isClosed && video.aid == current && video.cid.peek() == part,
      durationMs: () =>
          video.timeLength ?? video.plPlayerController.durationInMilliseconds,
      position: () =>
          video.playedTime ??
          Duration(milliseconds: video.currPosInMilliseconds),
      seek: video.seekTo,
      capture: () => video.player?.screenshot(),
    );
    _playback = (current, part, controls);
    return controls;
  }

  @override
  ReplyShare share() {
    if (video.isClosed) return const ReplyShare(video: true);
    if (videoType == VideoType.pgc || videoType == VideoType.pugv) {
      final intro = video.pgcIntroCtr;
      final info = intro.pgcItem;
      final cid = intro.cid.peek();
      final episode = intro.episodes.where((e) => e.cid == cid).firstOrNull;
      return ReplyShare(
        enterUri: 'bilibili://pgc/season/ep/${intro.epId}',
        cover: episode?.cover,
        title:
            episode?.shareCopy ??
            '${info.title} ${episode?.showTitle ?? episode?.longTitle ?? ''}'
                .trimRight(),
        publishedAt: episode?.pubTime,
        author: info.upInfo?.uname,
      );
    }
    final intro = video.ugcIntroCtr;
    final info = intro.videoDetail.peek();
    final cid = intro.cid.peek();
    final index = info.pages?.indexWhere((page) => page.cid == cid) ?? -1;
    return ReplyShare(
      video: true,
      part: index < 0 ? 1 : index + 1,
      cover: info.pic,
      title: info.title,
      publishedAt: info.pubdate,
      author: info.owner?.name,
    );
  }
}
