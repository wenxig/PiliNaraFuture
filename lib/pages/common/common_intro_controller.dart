import 'dart:async' show FutureOr, Timer;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/coins.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/presentation/actions.dart';
import 'package:pilinarafuture/features/watch_later/presentation/actions.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/stat_detail.dart';
import 'package:pilinarafuture/models_new/video/video_tag/data.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/triple_mixin.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

abstract class CommonIntroController extends GetxController
    with GetSingleTickerProviderStateMixin, TripleMixin, FavMixin {
  CommonIntroController(this.videoDetailCtr);
  String get heroTag => videoDetailCtr.heroTag;
  late final MediaOwner mediaOwner = videoDetailCtr.bindPlaylist((
    next: nextPlay,
    previous: prevPlay,
    hasEpisodes: () => hasEpisodes,
  ));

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
  bool get favoriteActive => !isClosed;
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
  Object? get coinTarget => getStat() == null ? null : (bvid, cid.peek());

  @override
  Future<LoadingState<void>> sendCoins(CoinChoice choice) =>
      VideoHttp.coinVideo(
        aid: IdUtils.bv2av(bvid),
        multiply: choice.count,
        selectLike: choice.like ? 1 : 0,
        referer: 'https://www.bilibili.com/video/$bvid',
      );

  @override
  void showCoinResult(CoinChoice choice, LoadingState<void> res) {
    if (res.isSuccess) {
      final stat = getStat()!;
      final coin = choice.count;
      SmartDialog.showToast(
        tr('pages.common.common_intro_controller.showtoast_b95df5a5'),
      );
      coinNum.value += coin;
      stat.coin += coin;
      if (choice.like && !hasLike.value) {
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
