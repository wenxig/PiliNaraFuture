import 'dart:async' show FutureOr, Timer;

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/watch_later/presentation/actions.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/stat_detail.dart';
import 'package:pilinarafuture/models_new/video/video_tag/data.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/triple_mixin.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

abstract class CommonIntroController extends GetxController
    with GetSingleTickerProviderStateMixin, TripleMixin, FavMixin {
  CommonIntroController(this.videoDetailCtr);
  String get heroTag => videoDetailCtr.heroTag;

  int get aid => videoDetailCtr.aid;
  String get bvid => videoDetailCtr.bvid;
  Signal<int> get cid => videoDetailCtr.cid;
  final VideoDetailController videoDetailCtr;

  // 是否稍后再看
  late final Signal<bool> hasLater;

  final Signal<List<VideoTagItem>?> videoTags = Signal<List<VideoTagItem>?>(
    null,
  );

  bool isProcessing = false;
  Future<void> handleAction(FutureOr Function() action) async {
    if (!isProcessing) {
      isProcessing = true;
      await action();
      isProcessing = false;
    }
  }

  @override
  late final isLogin = activeAccounts.main.isLogin;

  StatDetail? getStat();

  @override
  void updateFavCount(int count) {
    getStat()?.favorite += count;
  }

  final Signal<VideoDetailData> videoDetail = signal(VideoDetailData());

  void queryVideoIntro();

  bool get hasEpisodes;

  bool prevPlay({bool manual = false});
  bool nextPlay({bool manual = false});

  void actionShareVideo(BuildContext context);

  void onChangeEpisode(BaseEpisodeItem episode);

  // 同时观看
  final bool isShowOnlineTotal = Pref.enableOnlineTotal;
  // 当前分P弹幕数
  final bool isShowDmCount = Pref.enableDmCount;
  bool _fullscreenOnlineTotal = false;
  bool get _needsOnlineTotal => isShowOnlineTotal || _fullscreenOnlineTotal;

  // 是否正在进入应用内小窗
  bool isEnteringPip = false;
  bool _resourcesDisposed = false;
  int _pendingStaleRouteDeletes = 0;

  /// Pop 收起动画未结束即被新页面复用时，标记即将到达的旧路由延迟删除，
  /// 防止旧路由 dispose 误关闭已复用的活跃 controller。
  void expectStaleRouteDelete() {
    _pendingStaleRouteDeletes++;
  }

  void setFullscreenOnlineTotal(bool show) {
    if (_fullscreenOnlineTotal == show) return;
    final wasNeeded = _needsOnlineTotal;
    _fullscreenOnlineTotal = show;
    if (!wasNeeded && _needsOnlineTotal) {
      startTimer();
    } else if (wasNeeded && !_needsOnlineTotal) {
      cancelTimer();
    }
  }

  late final Signal<String> total = signal('1');
  Timer? timer;

  @override
  void onInit() {
    super.onInit();
    final args = videoDetailCtr.args;
    hasLater = Signal<bool>(
      args['viewLater'] ?? args['sourceType'] == SourceType.watchLater,
    );

    queryVideoIntro();
    startTimer();
  }

  void startTimer() {
    if (isClosed) return;
    if (_needsOnlineTotal) {
      queryOnlineTotal();
      timer ??= Timer.periodic(const Duration(seconds: 10), (Timer timer) {
        if (isClosed) {
          cancelTimer();
          return;
        }
        queryOnlineTotal();
      });
    }
  }

  void cancelTimer() {
    timer?.cancel();
    timer = null;
  }

  // 查看同时在看人数
  Future<void> queryOnlineTotal() async {
    if (isClosed || !_needsOnlineTotal) {
      return;
    }
    final result = await VideoHttp.onlineTotal(
      aid: aid,
      bvid: bvid,
      cid: cid.value,
    );
    if (!isClosed) {
      if (result case Success(:final response)) {
        total.value = response;
      }
    }
  }

  /// 子类覆写以释放自身持有的资源（如 ValueNotifier / ScrollController）；
  /// 由 [onClose] 与 [disposeAfterPip] 经幂等门控统一调用。
  @protected
  void disposeIntroResources() {}

  /// 退休小窗保活的旧简介 controller：路由 pop 时 onClose 因 isEnteringPip
  /// 跳过了清理，小窗关闭或被抢占后在此补执行资源释放（含在线人数轮询定时器）。
  void disposeAfterPip() {
    isEnteringPip = false;
    _pendingStaleRouteDeletes = 0;
    cancelTimer();
    if (_resourcesDisposed) return;
    _resourcesDisposed = true;
    disposeIntroResources();
    super.onClose();
  }

  @override
  void onClose() {
    if (_pendingStaleRouteDeletes > 0) {
      _pendingStaleRouteDeletes--;
      $reopenLifeCycle();
      return;
    }
    if (isEnteringPip) {
      return;
    }
    cancelTimer();
    if (_resourcesDisposed) return;
    _resourcesDisposed = true;
    disposeIntroResources();
    super.onClose();
  }

  @override
  Future<void> onPayCoin(int coin, bool coinWithLike) async {
    final stat = getStat();
    if (stat == null) {
      return;
    }
    final balance = coinBalances.main;
    final res = await VideoHttp.coinVideo(
      aid: IdUtils.bv2av(bvid),
      multiply: coin,
      selectLike: coinWithLike ? 1 : 0,
      referer: 'https://www.bilibili.com/video/$bvid',
    );
    if (!identical(balance, coinBalances.main)) return;
    if (res.isSuccess) {
      SmartDialog.showToast(
        tr('pages.common.common_intro_controller.showtoast_b95df5a5'),
      );
      coinNum.value += coin;
      balance.spend(coin);
      stat.coin += coin;
      if (coinWithLike && !hasLike.value) {
        stat.like++;
        hasLike.value = true;
      }
    } else {
      res.toast();
    }
  }

  Future<void> queryVideoTags() async {
    final result = await UserHttp.videoTags(bvid: bvid, cid: cid.value);
    videoTags.value = result.dataOrNull;
  }

  Future<void> viewLater() async {
    final res = await (hasLater.value
        ? removeFromWatchLater(aids: aid)
        : addToWatchLater(bvid: bvid));
    if (res.isSuccess) hasLater.invert();
  }
}

mixin FavMixin {
  Signal<bool> get hasFav;
  Set? favIds;
  int? quickFavId;
  late final enableQuickFav = Pref.enableQuickFav;
  final Signal<FavFolderData> favFolderData = signal(FavFolderData());

  (Object, int) get getFavRidType;

  Future<LoadingState<FavFolderData>> queryVideoInFolder() async {
    favIds = null;
    final (rid, type) = getFavRidType;
    final res = await FavHttp.videoInFolder(
      mid: activeAccounts.main.mid,
      rid: rid,
      type: type,
    );
    if (res case Success(:final response)) {
      favFolderData.value = response;
      favIds = response.list
          ?.where((item) => item.favState == 1)
          .map((item) => item.id)
          .toSet();
    }
    return res;
  }

  int get favFolderId {
    if (this.quickFavId != null) {
      return this.quickFavId!;
    }
    final quickFavId = Pref.quickFavId;
    final list = favFolderData.value.list!;
    if (quickFavId != null) {
      final folderInfo = list.firstWhereOrNull((e) => e.id == quickFavId);
      if (folderInfo != null) {
        return this.quickFavId = quickFavId;
      } else {
        prefs.remove(K.quickFavId);
      }
    }
    return this.quickFavId = list.first.id;
  }

  // 收藏
  void showFavBottomSheet(BuildContext context, {bool isLongPress = false}) {
    if (!activeAccounts.main.isLogin) {
      SmartDialog.showToast(
        tr('pages.common.common_intro_controller.showtoast_14a2c5dc'),
      );
      return;
    }
    // 快速收藏 &
    // 点按 收藏至默认文件夹
    // 长按选择文件夹
    if (enableQuickFav) {
      if (!isLongPress) {
        actionFavVideo(isQuick: true);
      } else {
        PageUtils.showFavBottomSheet(context: context, ctr: this);
      }
    } else if (!isLongPress) {
      PageUtils.showFavBottomSheet(context: context, ctr: this);
    }
  }

  void updateFavCount(int count);

  Future<void> actionFavVideo({bool isQuick = false}) async {
    final (rid, type) = getFavRidType;
    // 收藏至默认文件夹
    if (isQuick) {
      SmartDialog.showLoading(
        msg: tr('pages.common.common_intro_controller.msg_7af78bc8'),
      );
      queryVideoInFolder().then((res) async {
        if (res.isSuccess) {
          final hasFav = this.hasFav.value;
          final result = hasFav
              ? await FavHttp.unfavAll(rid: rid, type: type)
              : await FavHttp.favVideo(
                  resources: '$rid:$type',
                  addIds: favFolderId.toString(),
                );
          SmartDialog.dismiss();
          if (result.isSuccess) {
            updateFavCount(hasFav ? -1 : 1);
            this.hasFav.invert();
            SmartDialog.showToast(
              hasFav
                  ? tr(
                      'pages.common.common_intro_controller.showtoast_90368c21',
                    )
                  : tr(
                      'pages.common.common_intro_controller.showtoast_76f8baa2',
                    ),
            );
          } else {
            result.toast();
          }
        } else {
          SmartDialog.dismiss();
        }
      });
      return;
    }

    List<int?> addMediaIdsNew = [];
    List<int?> delMediaIdsNew = [];
    try {
      for (final i in favFolderData.value.list!) {
        bool isFaved = favIds?.contains(i.id) == true;
        if (i.favState == 1) {
          if (!isFaved) {
            addMediaIdsNew.add(i.id);
          }
        } else {
          if (isFaved) {
            delMediaIdsNew.add(i.id);
          }
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint(e.toString());
    }
    SmartDialog.showLoading(
      msg: tr('pages.common.common_intro_controller.msg_7af78bc8'),
    );
    final result = await FavHttp.favVideo(
      resources: '$rid:$type',
      addIds: addMediaIdsNew.join(','),
      delIds: delMediaIdsNew.join(','),
    );
    SmartDialog.dismiss();
    if (result.isSuccess) {
      Get.back();
      final newVal =
          addMediaIdsNew.isNotEmpty || favIds?.length != delMediaIdsNew.length;
      if (hasFav.value != newVal) {
        updateFavCount(newVal ? 1 : -1);
        hasFav.value = newVal;
      }
      SmartDialog.showToast(
        tr('pages.common.common_intro_controller.showtoast_d8b6e2a7', [
          newVal
              ? ''
              : tr('pages.common.common_intro_controller.argument_2cd0f3be'),
        ]),
      );
    } else {
      result.toast();
    }
  }
}
