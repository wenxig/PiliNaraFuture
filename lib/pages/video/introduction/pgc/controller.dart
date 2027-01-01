import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/action_scope.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/video/application/introduction.dart';
import 'package:pilinarafuture/features/video/application/reactions.dart';
import 'package:pilinarafuture/features/video/application/series_selection.dart';
import 'package:pilinarafuture/features/video/data/episode.dart';
import 'package:pilinarafuture/features/video/domain/episode_path.dart';
import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/pgc.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/pgc_episode_type.dart';
import 'package:pilinarafuture/models/common/video/play_repeat.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart'
    hide EpisodeItem;
import 'package:pilinarafuture/models_new/video/video_detail/stat_detail.dart';
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/dynamics_repost/view.dart';
import 'package:pilinarafuture/pages/share/view.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/playback/metadata.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

typedef OnChangePgcEpisode = void Function(
  BaseEpisodeItem episode, {
  PgcEpisodeType? episodeType,
  bool manual,
});

enum _SeasonAction { following, status, favorite }

class PgcIntroController extends CommonIntroController
    implements SeriesIntroduction {
  PgcIntroController(super.videoDetailCtr);

  late int seasonId;
  @override
  late int epId;

  bool get isAnime => pgcItem.type == 1 || pgcItem.type == 4;

  late final bool isPgc;
  late final Signal<PgcInfoModel> _catalog;
  ReadonlySignal<PgcInfoModel> get catalog => _catalog;
  @override
  PgcInfoModel get pgcItem => _catalog.peek();
  late final _seasonActions = ActionScope<_SeasonAction>(
    () => disposed ? null : (pgcItem, activeAccounts.revision),
  );
  late PgcEpisodeType episodeType;

  @override
  bool get hasEpisodes => episodes.length > 1;

  @override
  (Object, int) get getFavRidType => (epId, 24);

  @override
  StatDetail? getStat() => pgcItem.stat;

  late final Signal<bool> isFollowed = signal(false);
  late final Signal<int> followStatus = signal(-1);
  late final Signal<bool> isFav = signal((pgcItem.userStatus?.favored == 1));

  late int seasonIndex = 0;
  late int episodeIndex = 0;
  int sectionIndex = 0;
  int _playingSection = 0;
  int get visibleSectionEpisode =>
      sectionIndex == _playingSection ? pvIndex : -1;
  late int pvIndex = 0;

  @override
  void initialize() {
    final args = videoDetailCtr.args;
    seasonId = args['seasonId'];
    epId = args['epId'];
    isPgc = args['videoType'] == VideoType.pgc;
    _catalog = signal(args['pgcItem'] as PgcInfoModel);
    if (args['sectionIndex'] case final int value) {
      episodeType = .section;
      sectionIndex = _playingSection = value;
    } else {
      episodeType = .episode;
    }

    super.initialize();

    seasonIndex = _seasonPosition(pgcItem, seasonId);
    _updateEpisodeIndex(cid.value);

    _onGetPgcInfo();
  }

  void _onGetPgcInfo() {
    if (isPgc) {
      if (isLogin) {
        queryIsFollowed();
        queryPgcLikeCoinFav();
      }
      queryVideoTags();
    }
  }

  static int _seasonPosition(PgcInfoModel info, int id) =>
      math.max(0, info.seasons?.indexWhere((e) => e.seasonId == id) ?? 0);

  // 获取点赞/投币/收藏状态
  Future<void> queryPgcLikeCoinFav() async {
    final apply = reactions.read();
    final video = videoDetailCtr.sourceRevision;
    final session = activeAccounts.revision;
    final result = await VideoHttp.pgcLikeCoinFav(epId: epId);
    if (disposed ||
        session != activeAccounts.revision ||
        video != videoDetailCtr.sourceRevision) {
      return;
    }
    if (result case Success(:final response)) {
      apply((
        liked: response.like == 1,
        disliked: false,
        coins: response.coinNumber ?? 0,
        saved: response.favorite == 1,
      ));
      final stat = pgcItem.stat;
      if (hasLike.peek()) stat?.like = math.max(1, stat.like);
      if (hasFav.peek()) stat?.favorite = math.max(1, stat.favorite);
    } else {
      result.toast();
    }
  }

  @override
  int get copyright => 1;

  // 分享视频
  @override
  void actionShareVideo(BuildContext context) {
    String videoUrl =
        '${HttpString.baseUrl}/bangumi/play/ep$epId${videoDetailCtr.playedTimePos(false)}';
    showAppDialog<void>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          DialogOption(
            child: Text(
              tr('pages.video.introduction.pgc.controller.text_8e86f9b1'),
              style: const TextStyle(fontSize: 14),
            ),
            onPressed: () {
              dismissRoute(dialogContext);
              Utils.copyText(videoUrl);
            },
          ),
          DialogOption(
            child: Text(
              tr('pages.video.introduction.pgc.controller.text_be06288e'),
              style: const TextStyle(fontSize: 14),
            ),
            onPressed: () {
              dismissRoute(dialogContext);
              PiliAndroidHelper.openUrl(videoUrl);
            },
          ),
          DialogOption(
            child: Text(
              tr('pages.video.introduction.pgc.controller.text_1a24caba'),
              style: const TextStyle(fontSize: 14),
            ),
            onPressed: () {
              final item = findEpisode(cid.value);
              dismissRoute(dialogContext);
              ShareUtils.shareText(
                '${pgcItem.title} ${item.showTitle}'
                ' - $videoUrl',
              );
            },
          ),
          if (isLogin)
            DialogOption(
              child: Text(
                tr('pages.video.introduction.pgc.controller.text_d8216c17'),
                style: const TextStyle(fontSize: 14),
              ),
              onPressed: () {
                dismissRoute(dialogContext);
                final item = findEpisode(cid.value);
                showAppSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  enableDrag: false,
                  builder: (context) => RepostPanel(
                    rid: epId,
                    /*
                    1：番剧 // 4097
                    2：电影 // 4098
                    3：纪录片 // 4101
                    4：国创 // 4100
                    5：电视剧 // 4099
                    6：漫画
                    7：综艺 // 4099
                  */
                    dynType: switch (pgcItem.type) {
                      1 => 4097,
                      2 => 4098,
                      3 => 4101,
                      4 => 4100,
                      5 || 7 => 4099,
                      _ => -1,
                    },
                    pic: pgcItem.cover,
                    title: '${pgcItem.title}\n${item.showTitle}',
                    uname: '',
                    replyInfo: (
                      oid: videoDetailCtr.aid,
                      replyType: videoDetailCtr.videoType.replyType,
                    ),
                  ),
                );
              },
            ),
          if (isLogin)
            DialogOption(
              child: Text(
                tr('pages.video.introduction.pgc.controller.text_49a4223a'),
                style: const TextStyle(fontSize: 14),
              ),
              onPressed: () {
                dismissRoute(dialogContext);
                try {
                  final item = findEpisode(cid.value);
                  final title =
                      item.shareCopy ??
                      '${pgcItem.title} ${item.showTitle ?? item.longTitle}';
                  showPrivateShare(
                    context,
                    content: {
                      "id": epId.toString(),
                      "title": title,
                      "url": item.shareUrl,
                      "headline": title,
                      "source": 16,
                      "thumb": item.cover,
                      "source_desc": BiliUtils.pgcType2Label(pgcItem.type),
                    },
                  );
                } catch (e) {
                  SmartDialog.showToast(e.toString());
                }
              },
            ),
        ],
      ),
    );
  }

  void _updateEpisodeIndex(int cid) {
    final index = math.max(0, episodes.indexWhere((e) => e.cid == cid));
    if (episodeType == .episode) {
      episodeIndex = index;
      pvIndex = -1;
    } else {
      episodeIndex = -1;
      pvIndex = index;
    }
  }

  late final _selection = SeriesSelection(
    owner: () => disposed
        ? null
        : (
            videoDetailCtr.sourceRevision,
            activeAccounts.revision,
            videoDetailCtr.ownsPlayback,
          ),
    resolve: (aid, bvid) => resolveVideoCid(aid: aid, bvid: bvid),
    commit: _applyEpisode,
    failed: (error) {
      if (error.kind == FailureKind.unavailable) {
        SmartDialog.showToast(
          tr('pages.video.introduction.pgc.controller.showtoast_e40fcb16'),
        );
      } else {
        error.toast();
      }
    },
  );

  @override
  Future<bool> onChangeEpisode(
    BaseEpisodeItem episode, {
    bool manual = false,
    PgcEpisodeType? episodeType,
  }) {
    if (episode is! EpisodeItem || disposed) return Future.value(false);
    final kind = episodeType ?? this.episodeType;
    final section = kind == PgcEpisodeType.section
        ? (episodeType == null ? _playingSection : sectionIndex)
        : null;
    return _selection.episode(
      pgcItem,
      episode,
      section: section,
      manual: manual,
    );
  }

  void _applyEpisode(ResolvedEpisode next, {required bool manual}) {
    final changed = !identical(next.info, pgcItem);
    final player = videoDetailCtr.plPlayerController;
    if (manual) player.markManualEpisodeChange();
    player.pause();
    // Flush the old season and episode together before installing the new pair.
    videoDetailCtr
      ..saveWatchProgress()
      ..onReset();
    epId = next.id;
    seasonId = next.season;
    episodeType = next.section == null ? .episode : .section;
    _playingSection = next.section ?? 0;
    if (changed || next.section != null) sectionIndex = _playingSection;
    if (changed) {
      seasonIndex = _seasonPosition(next.info, seasonId);
      isFollowed.value = false;
      followStatus.value = -1;
      isFav.value = next.info.userStatus?.favored == 1;
    }
    reactions.reset();
    videoDetailCtr
      ..epId = epId
      ..seasonId = seasonId
      ..pgcType = next.info.type ?? videoDetailCtr.pgcType
      ..bvid = next.bvid
      ..aid = next.aid;
    if (changed) _catalog.value = next.info;
    _updateEpisodeIndex(next.cid);
    videoDetailCtr.cid.value = next.cid;
    if (next.item.cover case final cover? when cover.isNotEmpty) {
      videoDetailCtr.cover.value = cover;
    }
    videoDetailCtr.queryVideoUrl();
    videoDetailCtr.replies?.switchSubject();
    hasLater.value = videoDetailCtr.sourceType == SourceType.watchLater;
    videoTags.value = null;
    queryOnlineTotal();
    queryVideoIntro(next.item);
    if (isPgc) {
      if (isLogin) {
        queryPgcLikeCoinFav();
        if (changed) queryIsFollowed();
      }
      queryVideoTags();
    }
  }

  Future<void> pgcAdd() => _follow(true);
  Future<void> pgcDel() => _follow(false);
  Future<void> _follow(bool add) =>
      _seasonActions.run(.following, (current) async {
        final result = await (add
            ? VideoHttp.pgcAdd(seasonId: pgcItem.seasonId)
            : VideoHttp.pgcDel(seasonId: pgcItem.seasonId));
        if (!current()) return;
        if (result case Success(:final response)) {
          _seasonActions.invalidate(.following);
          isFollowed.value = add;
          if (add) followStatus.value = 2;
          SmartDialog.showToast(response);
        } else {
          result.toast();
        }
      });

  Future<void> pgcUpdate(int status) =>
      _seasonActions.run(.status, (current) async {
        final result = await VideoHttp.pgcUpdate(
          seasonId: pgcItem.seasonId.toString(),
          status: status,
        );
        if (!current()) return;
        if (result case Success(:final response)) {
          _seasonActions.invalidate(.following);
          followStatus.value = status;
          SmartDialog.showToast(response);
        } else {
          result.toast();
        }
      });

  @override
  bool prevPlay({bool manual = false}) => _move(forward: false, manual: manual);

  @override
  bool nextPlay({bool manual = false}) => _move(forward: true, manual: manual);

  bool _move({required bool forward, required bool manual}) {
    if (disposed) return false;
    final list = episodes;
    final index = adjacentIndex(
      list.indexWhere((e) => e.cid == cid.peek()),
      list.length,
      forward: forward,
      cycle:
          videoDetailCtr.plPlayerController.playRepeat == PlayRepeat.listCycle,
    );
    if (index == null) return false;
    onChangeEpisode(list[index], manual: manual);
    return true;
  }

  // 一键三连
  @override
  Future<void> actionTriple() {
    feedBack();
    return react(.triple, () async {
      final result = await VideoHttp.pgcTriple(epId: epId, seasonId: seasonId);
      return result.mapSuccess(
        (value) => ReactionReceipt.triple(
          liked: value.like == 1,
          saved: value.favorite == 1,
          paid: value.coin == 1,
        ),
      );
    });
  }

  Future<void> queryIsFollowed() async {
    final current = _seasonActions.begin(.following);
    final res = await PgcHttp.seasonStatus(seasonId);
    if (!current()) return;
    if (res case Success(:final response)) {
      isFollowed.value = response['follow'] == 1;
      followStatus.value = response['follow_status'] ?? -1;
    }
  }

  @override
  List<EpisodeItem> get episodes {
    if (episodeType == .section) {
      return pgcItem.sections?.elementAtOrNull(_playingSection)?.episodes ??
          const [];
    }
    return pgcItem.episodes ?? const [];
  }

  EpisodeItem findEpisode(int cid) {
    return episodes.firstWhere((e) => e.cid == cid);
  }

  @override
  void queryVideoIntro([EpisodeItem? episode]) {
    episode ??= findEpisode(cid.value);
    videoDetail
      ..value.title = episode.showTitle
      ..notifyMutation();
    mediaSystem?.controls.publish(
      mediaOwner.episodeTrack(episode, cid.value, pgcItem.title),
    );
  }

  Future<void> onFavPugv(bool isFav) => _seasonActions.run(.favorite, (
    current,
  ) async {
    final res = isFav
        ? await FavHttp.delFavPugv(seasonId)
        : await FavHttp.addFavPugv(seasonId);
    if (!current()) return;
    if (res.isSuccess) {
      this.isFav.value = !isFav;
      SmartDialog.showToast(
        tr('pages.video.introduction.pgc.controller.showtoast_d8b6e2a7', [
          isFav
              ? tr('pages.video.introduction.pgc.controller.argument_2cd0f3be')
              : '',
        ]),
      );
    } else {
      res.toast();
    }
  });

  bool _changingSeason = false;
  bool get changingSeason => _changingSeason;
  Future<bool> changeSeason(int seasonId) async {
    if (disposed || _changingSeason) return false;
    _changingSeason = true;
    SmartDialog.showLoading<void>();
    try {
      return await _selection.season(
        seasonId,
        (id) => SearchHttp.pgcInfo(seasonId: id, epId: epId),
      );
    } finally {
      SmartDialog.dismiss<void>(status: SmartStatus.loading);
      _changingSeason = false;
    }
  }
}
