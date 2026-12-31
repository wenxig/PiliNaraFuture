import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show ReloadMixin;
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/features/people/presentation/following.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models_new/member_card_info/data.dart';
import 'package:pilinarafuture/models_new/relation/data.dart';
import 'package:pilinarafuture/models_new/video/video_ai_conclusion/model_result.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/models_new/video/video_detail/staff.dart';
import 'package:pilinarafuture/models_new/video/video_detail/stat_detail.dart';
import 'package:pilinarafuture/pages/ai_chat/controller.dart';
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/share_dialog.dart';
import 'package:pilinarafuture/pages/video/related/controller.dart';
import 'package:pilinarafuture/pages/video/reply/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/services/service_locator.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/extension/size_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/request_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class UgcIntroController extends CommonIntroController with ReloadMixin {
  UgcIntroController(super.videoDetailCtr);

  late final Signal<bool> expand;
  final Signal<bool> status = signal(true);

  // up主粉丝数
  final Signal<MemberCardInfoData> userStat = signal(MemberCardInfoData());
  // 关注状态 默认未关注
  late final Signal<RelationData> followStatus = Signal(const RelationData());
  late final MapSignal staffRelations = MapSignal({});

  // 是否点踩
  final Signal<bool> hasDislike = signal(false);

  late final showArgueMsg = Pref.showArgueMsg;
  late final enableAi = Pref.enableAi;
  late final horizontalMemberPage = Pref.horizontalMemberPage;

  AiConclusionResult? aiConclusionResult;

  late final Map<int?, bool> seasonFavState = {};

  int? _seasonCid;
  int? get seasonCid => _seasonCid;
  late int _sectionIndex = 0;
  int get sectionIndex => _sectionIndex;
  late int _seasonIndex = 0;
  int get seasonIndex => _seasonIndex;
  late int _partIndex = 0;
  int get partIndex => _partIndex;
  final indexNotifier = ValueNotifier(null);

  @override
  bool get hasEpisodes {
    if (videoDetailCtr.isPlayAll) {
      return videoDetailCtr.mediaList.length > 1;
    }
    return videoDetail.peek().hasSeasonOrParts;
  }

  @override
  void onInit() {
    super.onInit();
    final alwaysExpandIntroPanel = Pref.alwaysExpandIntroPanel;
    expand = Signal<bool>(alwaysExpandIntroPanel);
    if (!alwaysExpandIntroPanel && Pref.expandIntroPanelH) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!expand.value && !DeviceUtils.size.isPortrait) {
          expand.invert();
        }
      });
    }
    videoDetail.value.title = videoDetailCtr.args['title'] ?? '';
  }

  // 获取视频简介&分p
  @override
  Future<void> queryVideoIntro() async {
    queryVideoTags();
    final res = await VideoHttp.videoIntro(bvid: bvid);
    if (isClosed) return;
    if (res case Success(:final response)) {
      if (response.redirectUrl != null &&
          videoDetailCtr.epId == null &&
          videoDetailCtr.seasonId == null) {
        openSeriesLink(response.redirectUrl!, off: true);
        return;
      }
      videoPlayerServiceHandler?.onVideoDetailChange(
        response,
        cid.value,
        heroTag,
      );
      final currentDetail = videoDetail.value;
      if (currentDetail.ugcSeason?.id == response.ugcSeason?.id) {
        // keep reversed season
        response.ugcSeason = currentDetail.ugcSeason;
      }
      if (currentDetail.cid == response.cid) {
        // keep reversed pages
        response
          ..pages = currentDetail.pages
          ..listOrder = currentDetail.listOrder
          ..originalPages = currentDetail.originalPages;
      }
      videoDetail.value = response;
      updateIndex(data: response);
      // UGC 开播 / 切稿件：按作者注入 effective 默认倍速（幂等，可与 playerInit 重复调用）
      unawaited(
        videoDetailCtr.plPlayerController.applyAuthorDefaultSpeed(
          response.owner?.mid,
        ),
      );
      try {
        if (videoDetailCtr.cover.value.isEmpty ||
            (videoDetailCtr.videoUrl.isNullOrEmpty &&
                !videoDetailCtr.isQuerying)) {
          videoDetailCtr.cover.value = response.pic ?? '';
        }
        if (videoDetailCtr.showReply) {
          try {
            Get.find<VideoReplyController>(tag: heroTag)
              ..count.value = response.stat?.reply ?? 0
              ..intro = response.desc?.trim();
          } catch (_) {}
        }
      } catch (_) {}
      queryUserStat(response.staff);
      videoDetailCtr.onPartsLoaded();
    } else {
      res.toast();
      status.value = false;
    }

    if (isLogin) {
      queryAllStatus();
      queryFollowStatus();
    }
  }

  void updateIndex({VideoDetailData? data, bool force = false}) {
    data ??= videoDetail.peek();

    final pages = data.pages;
    if (pages != null && pages.length > 1) {
      final cid = this.cid.peek();
      _partIndex = math.max(0, pages.indexWhere((e) => e.cid == cid));
    } else {
      _partIndex = 0;
    }

    final seasonCid = data.cid;
    if (force || _seasonCid != seasonCid) {
      _seasonCid = seasonCid;
      final season = data.ugcSeason;
      if (season == null) {
        _seasonIndex = 0;
      } else {
        for (final (sectionIndex, section) in season.sections!.indexed) {
          final episodes = section.episodes!;
          for (final (seasonIndex, episode) in episodes.indexed) {
            if (episode.cid == seasonCid) {
              _sectionIndex = sectionIndex;
              _seasonIndex = seasonIndex;
              break;
            }
          }
        }
      }
    }

    // ignore: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
    indexNotifier.notifyListeners();
  }

  // 获取up主粉丝数
  Future<void> queryUserStat(List<Staff>? staff) async {
    if (staff != null && staff.isNotEmpty) {
      final res = await biliHttp.get(
        Api.relations,
        queryParameters: {'fids': staff.map((item) => item.mid).join(',')},
      );
      if (res.data['code'] == 0) {
        staffRelations.addAll({'status': true, ...?res.data['data']});
      }
    } else {
      final mid = videoDetail.value.owner?.mid;
      if (mid == null) {
        return;
      }
      final res = await MemberHttp.memberCardInfo(mid: mid);
      if (res case Success(:final response)) {
        userStat.value = response;
      }
    }
  }

  Future<void> queryAllStatus() async {
    final result = await VideoHttp.videoRelation(bvid: bvid);
    if (result case Success(:final response)) {
      late final stat = videoDetail.value.stat;
      if (response.like!) {
        stat?.like = math.max(1, stat.like);
      }
      if (response.favorite!) {
        stat?.favorite = math.max(1, stat.favorite);
      }
      hasLike.value = response.like!;
      hasDislike.value = response.dislike!;
      coinNum.value = response.coin!;
      hasFav.value = response.favorite!;
    }
  }

  // 一键三连
  @override
  Future<void> actionTriple() async {
    feedBack();
    if (!isLogin) {
      SmartDialog.showToast(
        tr('pages.video.introduction.ugc.controller.showtoast_14a2c5dc'),
      );
      return;
    }
    if (hasLike.value && hasCoin && hasFav.value) {
      // 已点赞、投币、收藏
      SmartDialog.showToast(
        tr('pages.video.introduction.ugc.controller.showtoast_d424f8d1'),
      );
      return;
    }
    final balance = coinBalances.main;
    final result = await VideoHttp.ugcTriple(bvid: bvid);
    if (!identical(balance, coinBalances.main)) return;
    if (result case Success(:final response)) {
      late final stat = videoDetail.value.stat;
      if (response.like == true && !hasLike.value) {
        stat?.like++;
        hasLike.value = true;
      }
      if (response.coin == true && !hasCoin) {
        stat?.coin += 2;
        coinNum.value = 2;
        balance.spend(2);
      }
      if (response.fav == true && !hasFav.value) {
        stat?.favorite++;
        hasFav.value = true;
      }
      hasDislike.value = false;
      if (!hasCoin) {
        SmartDialog.showToast(
          tr('pages.video.introduction.ugc.controller.showtoast_d5ccb826'),
        );
      } else {
        SmartDialog.showToast(
          tr('pages.video.introduction.ugc.controller.showtoast_dc3a40a6'),
        );
      }
    } else {
      result.toast();
    }
  }

  // （取消）点赞
  @override
  Future<void> actionLikeVideo() async {
    if (!isLogin) {
      SmartDialog.showToast(
        tr('pages.video.introduction.ugc.controller.showtoast_14a2c5dc'),
      );
      return;
    }
    if (videoDetail.value.stat == null) {
      return;
    }
    final newVal = !hasLike.value;
    if (await RequestUtils.setVideoLike(bvid, newVal)) {
      videoDetail.value.stat?.like += newVal ? 1 : -1;
      hasLike.value = newVal;
      if (newVal) {
        hasDislike.value = false;
      }
    }
  }

  Future<void> actionDislikeVideo() async {
    if (!isLogin) {
      SmartDialog.showToast(
        tr('pages.video.introduction.ugc.controller.showtoast_14a2c5dc'),
      );
      return;
    }
    final res = await VideoHttp.dislikeVideo(
      bvid: bvid,
      type: !hasDislike.value,
    );
    if (res.isSuccess) {
      if (!hasDislike.value) {
        SmartDialog.showToast(
          tr('pages.video.introduction.ugc.controller.showtoast_9ebeb188'),
        );
        hasDislike.value = true;
        if (hasLike.value) {
          videoDetail.value.stat?.like--;
          hasLike.value = false;
        }
      } else {
        SmartDialog.showToast(
          tr('pages.video.introduction.ugc.controller.showtoast_65096626'),
        );
        hasDislike.value = false;
      }
    } else {
      res.toast();
    }
  }

  @override
  int get copyright => videoDetail.value.copyright ?? 1;

  @override
  (Object, int) get getFavRidType => (aid, 2);

  @override
  StatDetail? getStat() => videoDetail.value.stat;

  // 分享视频
  @override
  void actionShareVideo(BuildContext context) {
    final detail = videoDetail.value;
    showVideoShareDialog(
      context,
      isLogin: isLogin,
      bvid: bvid,
      aid: aid,
      title: detail.title ?? '',
      detail: detail,
      cid: cid.value,
      position: videoDetailCtr.playedTime,
    );
  }

  // 查询关注状态
  Future<void> queryFollowStatus() async {
    if (isClosed) return;
    final videoDetail = this.videoDetail.value;
    if (videoDetail.owner == null || videoDetail.staff?.isNotEmpty == true) {
      return;
    }
    final res = await activeRelationships.read(videoDetail.owner!.mid!);
    if (!isClosed) {
      if (res case Success(:final response)
          when this.videoDetail.value.owner?.mid == videoDetail.owner?.mid) {
        followStatus.value = response;
      }
    }
  }

  // 关注/取关up
  Future<void> actionRelationMod(BuildContext context) async {
    if (!isLogin) {
      SmartDialog.showToast(
        tr('pages.video.introduction.ugc.controller.showtoast_14a2c5dc'),
      );
      return;
    }
    final videoDetail = this.videoDetail.value;
    if (videoDetail.staff?.isNotEmpty == true) {
      return;
    }
    int? mid = videoDetail.owner?.mid;
    if (mid == null) {
      return;
    }
    bool current() => !isClosed && this.videoDetail.peek().owner?.mid == mid;
    final status = followStatus.peek();
    if (status.displayAttribute == 128) {
      final result = await activeRelationships.change(mid, .unblock);
      if (!current()) return;
      if (result.isSuccess) {
        followStatus.value = const RelationData(attribute: 0);
      } else {
        result.toast();
      }
      return;
    }
    await editFollowing(
      context: context,
      mid: mid,
      isFollow: status.followed,
      followStatus: status,
      onChanged: (value) {
        if (current()) followStatus.value = value;
      },
    );
  }

  // 修改分P或番剧分集
  @override
  Future<bool> onChangeEpisode(
    BaseEpisodeItem episode, {
    bool isStein = false,
    bool manual = false,
    Duration? seekTo,
  }) async {
    try {
      final String bvid = episode.bvid ?? this.bvid;
      final int aid = episode.aid ?? IdUtils.bv2av(bvid);
      int? cid = episode.cid;
      Dimension? dimension;
      if (cid == null) {
        if (await resolveVideoPart(aid: aid, bvid: bvid) case final res?) {
          cid = res.cid;
          dimension = res.dimension;
        }
      }
      if (cid == null) {
        return false;
      }

      if (manual) {
        videoDetailCtr.plPlayerController.markManualEpisodeChange();
      }

      final String? cover = episode.cover;

      // 重新获取视频资源
      if (videoDetailCtr.isPlayAll) {
        if (videoDetailCtr.mediaList.indexWhere((item) => item.bvid == bvid) ==
            -1) {
          if (dimension == null && episode is EpisodeItem) {
            dimension = episode.page?.dimension;
          }
          openVideo(
            bvid: bvid,
            cid: cid,
            cover: cover,
            dimension: dimension,
            title: episode.title,
          );
          return false;
        }
      }

      final lastBvid = videoDetailCtr.bvid;

      videoDetailCtr
        ..plPlayerController.pause()
        ..makeHeartBeat()
        ..updateMediaListHistory(aid)
        ..onReset(isStein: isStein)
        ..bvid = bvid
        ..aid = aid
        ..cid.value = cid;
      if (seekTo != null) {
        videoDetailCtr.defaultST = seekTo;
      }
      videoDetailCtr.queryVideoUrl();

      if (lastBvid != bvid) {
        reload = true;
        aiConclusionResult = null;
        if (Get.isRegistered<AiChatController>(tag: heroTag)) {
          Get.find<AiChatController>(tag: heroTag).clearMessages();
        }

        if (cover != null && cover.isNotEmpty) {
          videoDetailCtr.cover.value = cover;
        }

        // 重新请求相关视频
        if (videoDetailCtr.plPlayerController.showRelatedVideo) {
          try {
            Get.find<RelatedController>(tag: heroTag)
              ..bvid = bvid
              ..replaceQuery();
          } catch (_) {}
        }

        // 重新请求评论
        if (videoDetailCtr.showReply) {
          try {
            final replyCtr = Get.find<VideoReplyController>(tag: heroTag);
            if (replyCtr.loadingState.value is! Loading) {
              replyCtr.onReload();
            }
          } catch (_) {}
        }

        hasLater.value = videoDetailCtr.sourceType == SourceType.watchLater;
        queryVideoIntro();
      } else {
        updateIndex();
        if (episode is Part) {
          final videoDetail = this.videoDetail.value;
          videoPlayerServiceHandler?.onVideoDetailChange(
            episode,
            cid,
            heroTag,
            artist: videoDetail.owner?.name,
            cover: videoDetail.pic,
          );
        }
      }

      queryOnlineTotal();
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('ugc onChangeEpisode: $e');
      return false;
    }
  }

  @override
  void disposeIntroResources() {
    indexNotifier.dispose();
  }

  @override
  void onClose() {
    if (kDebugMode) {
      logger.i(
        '[UgcIntroController] onClose() called, isEnteringPip: $isEnteringPip',
      );
    }
    super.onClose();
  }

  bool _isShuffleMode(bool isPart) {
    final videoDetail = this.videoDetail.value;
    if (isPart) return videoDetail.listOrder.isShuffle;
    if (videoDetailCtr.isPlayAll) return videoDetailCtr.listOrder.isShuffle;
    if (videoDetail.ugcSeason != null) {
      return videoDetail.ugcSeason!.sections![sectionIndex].listOrder.isShuffle;
    }
    return false;
  }

  /// 播放上一个
  @override
  bool prevPlay({bool skipPart = false, bool manual = false}) {
    final List<BaseEpisodeItem> episodes = <BaseEpisodeItem>[];
    bool isPart = false;
    final videoDetail = this.videoDetail.value;
    if (!skipPart && videoDetail.hasParts) {
      isPart = true;
      episodes.addAll(videoDetail.pages!);
    } else if (videoDetailCtr.isPlayAll) {
      episodes.addAll(videoDetailCtr.mediaList);
    } else if (videoDetail.hasSeason) {
      for (final section in videoDetail.ugcSeason!.sections!) {
        episodes.addAll(section.episodes!);
      }
    }

    final targetCid = skipPart ? seasonCid : this.cid.peek();
    final currIndex = episodes.indexWhere((e) => e.cid == targetCid);

    int prevIndex = currIndex - 1;
    final playRepeat = videoDetailCtr.plPlayerController.playRepeat;

    // 列表循环
    if (prevIndex < 0) {
      if (isPart &&
          (videoDetailCtr.isPlayAll || videoDetail.ugcSeason != null)) {
        return prevPlay(skipPart: true, manual: manual);
      }
      if (_isShuffleMode(isPart)) {
        return false;
      }
      if (playRepeat == PlayRepeat.listCycle) {
        prevIndex = episodes.length - 1;
      } else {
        return false;
      }
    }

    int? cid = episodes[prevIndex].cid;
    while (cid == null) {
      prevIndex--;
      if (prevIndex < 0) {
        return false;
      }
      cid = episodes[prevIndex].cid;
    }

    if (cid != this.cid.value) {
      onChangeEpisode(episodes[prevIndex], manual: manual);
      return true;
    } else {
      return false;
    }
  }

  /// 列表循环或者顺序播放时，自动播放下一个
  @override
  bool nextPlay({bool skipPart = false, bool manual = false}) {
    try {
      final List<BaseEpisodeItem> episodes = <BaseEpisodeItem>[];
      bool isPart = false;
      final videoDetail = this.videoDetail.value;

      // part -> playall -> season
      if (!skipPart && videoDetail.hasParts) {
        isPart = true;
        final List<Part> pages = videoDetail.pages!;
        episodes.addAll(pages);
      } else if (videoDetailCtr.isPlayAll) {
        episodes.addAll(videoDetailCtr.mediaList);
      } else if (videoDetail.ugcSeason != null) {
        for (final section in videoDetail.ugcSeason!.sections!) {
          episodes.addAll(section.episodes!);
        }
      }

      final PlayRepeat playRepeat =
          videoDetailCtr.plPlayerController.playRepeat;

      if (episodes.isEmpty) {
        if (playRepeat == PlayRepeat.listCycle) {
          videoDetailCtr.plPlayerController.play(
            repeat: true,
            userInitiated: manual,
          );
          return true;
        }
        if (playRepeat == PlayRepeat.autoPlayRelated &&
            videoDetailCtr.plPlayerController.showRelatedVideo) {
          return playRelated();
        }
        return false;
      }

      final targetCid = skipPart ? seasonCid : this.cid.peek();
      final currIndex = episodes.indexWhere((e) => e.cid == targetCid);

      int nextIndex = currIndex + 1;

      if (!isPart &&
          videoDetailCtr.isPlayAll &&
          currIndex == episodes.length - 2) {
        videoDetailCtr.getMediaList();
      }

      // 列表循环
      if (nextIndex >= episodes.length) {
        if (isPart &&
            (videoDetailCtr.isPlayAll || videoDetail.ugcSeason != null)) {
          return nextPlay(skipPart: true, manual: manual);
        }

        if (_isShuffleMode(isPart)) {
          return false;
        }
        if (playRepeat == PlayRepeat.listCycle) {
          nextIndex = 0;
        } else if (playRepeat == PlayRepeat.autoPlayRelated &&
            videoDetailCtr.plPlayerController.showRelatedVideo) {
          return playRelated();
        } else {
          return false;
        }
      }

      int? cid = episodes[nextIndex].cid;
      while (cid == null) {
        nextIndex++;
        if (nextIndex >= episodes.length) {
          return false;
        }
        cid = episodes[nextIndex].cid;
      }

      if (cid != this.cid.value) {
        onChangeEpisode(episodes[nextIndex], manual: manual);
        return true;
      } else {
        return false;
      }
    } catch (_) {
      return false;
    }
  }

  bool playRelated() {
    RelatedController relatedCtr;
    if (Get.isRegistered<RelatedController>(tag: heroTag)) {
      relatedCtr = Get.find<RelatedController>(tag: heroTag);
    } else {
      relatedCtr = Get.put(
        RelatedController(bvid: bvid, autoQuery: false),
        tag: heroTag,
      )..queryData().whenComplete(playRelated);
      return false;
    }

    if (relatedCtr.loadingState.value case Success(:final response)) {
      final firstItem = response?.firstOrNull;
      if (firstItem == null) {
        SmartDialog.showToast(
          tr('pages.video.introduction.ugc.controller.showtoast_c0395b1a'),
        );
        return false;
      }
      onChangeEpisode(
        BaseEpisodeItem(
          aid: firstItem.aid,
          bvid: firstItem.bvid,
          cid: firstItem.cid,
          cover: firstItem.cover,
        ),
      );
      return true;
    }

    return false;
  }

  // ai总结
  static Future<AiConclusionResult?> getAiConclusion(
    String bvid,
    int cid,
    int? mid,
  ) async {
    if (!activeAccounts.heartbeat.isLogin) {
      SmartDialog.showToast(
        tr('pages.video.introduction.ugc.controller.showtoast_14a2c5dc'),
      );
      return null;
    }
    SmartDialog.showLoading(
      msg: tr('pages.video.introduction.ugc.controller.msg_fd0fd438'),
    );
    final res = await VideoHttp.aiConclusion(bvid: bvid, cid: cid, upMid: mid);
    SmartDialog.dismiss();
    if (res case Success(:final response)) {
      return response.modelResult;
    } else if (res is Failure && res.code == 1) {
      SmartDialog.showToast(
        tr('pages.video.introduction.ugc.controller.showtoast_641c03af'),
      );
    } else {
      SmartDialog.showToast(
        tr('pages.video.introduction.ugc.controller.showtoast_29ec0194'),
      );
    }
    return null;
  }

  Future<void> aiConclusion() async {
    aiConclusionResult = await getAiConclusion(
      bvid,
      cid.value,
      videoDetail.value.owner?.mid,
    );
  }
}
