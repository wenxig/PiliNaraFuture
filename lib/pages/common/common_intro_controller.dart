import 'dart:async' show FutureOr, Timer;
import 'dart:math';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/action_scope.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/coins.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/presentation/actions.dart';
import 'package:pilinarafuture/features/video/application/introduction.dart';
import 'package:pilinarafuture/features/video/application/reactions.dart';
import 'package:pilinarafuture/features/video/presentation/reactions.dart';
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
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

enum IntroRequest { online, tags, watchLater, summary }

abstract class CommonIntroController extends ViewModel
    with TripleMixin, FavMixin
    implements VideoIntroduction {
  CommonIntroController(this.videoDetailCtr);
  String get heroTag => videoDetailCtr.heroTag;
  late final MediaOwner mediaOwner = videoDetailCtr.bindPlaylist((
    next: nextPlay,
    previous: prevPlay,
    hasEpisodes: () => hasEpisodes,
  ));

  int get aid => videoDetailCtr.aid;
  String get bvid => videoDetailCtr.bvid;
  @override
  Signal<int> get cid => videoDetailCtr.cid;
  final VideoDetailController videoDetailCtr;

  // 是否稍后再看
  late final Signal<bool> hasLater;

  final Signal<List<VideoTagItem>?> videoTags = Signal<List<VideoTagItem>?>(
    null,
  );

  late final requests = ActionScope<IntroRequest>(
    () => disposed
        ? null
        : (videoDetailCtr.sourceRevision, activeAccounts.revision),
  );

  @override
  bool get isLogin => activeAccounts.main.isLogin;

  StatDetail? getStat();

  @override
  bool get favoriteActive => !disposed;
  @override
  void updateFavCount(int count) => reactions.favorite(count > 0);

  @override
  void updateReactions(ReactionDelta delta) {
    final stat = getStat();
    if (stat == null) return;
    stat
      ..like = max(0, stat.like + delta.likes)
      ..favorite = max(0, stat.favorite + delta.favorites)
      ..coin += delta.coins;
  }

  @override
  void actionLikeVideo() => react(.like, () async {
    final next = !hasLike.peek();
    final result = await VideoHttp.likeVideo(bvid: bvid, type: next);
    return result.mapSuccess(
      (value) => ReactionReceipt(
        like: next,
        message: next
            ? value
            : tr('pages.video.introduction.ugc.controller.showtoast_341f41d6'),
      ),
    );
  });

  @override
  final Signal<VideoDetailData> videoDetail = signal(VideoDetailData());

  void queryVideoIntro();

  bool get hasEpisodes;

  bool prevPlay({bool manual = false});
  bool nextPlay({bool manual = false});
  FutureOr<bool> continueAfterCompletion() => nextPlay();

  void actionShareVideo(BuildContext context);

  void onChangeEpisode(BaseEpisodeItem episode);

  // 同时观看
  final bool isShowOnlineTotal = prefs.read(K.enableOnlineTotal);
  // 当前分P弹幕数
  final bool isShowDmCount = prefs.read(K.enableDmCount);
  bool _fullscreenOnlineTotal = false;
  bool get _needsOnlineTotal => isShowOnlineTotal || _fullscreenOnlineTotal;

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
  void initialize() {
    super.initialize();
    final args = videoDetailCtr.args;
    hasLater = Signal<bool>(
      args['viewLater'] ?? args['sourceType'] == SourceType.watchLater,
    );

    videoDetailCtr.firstFrame.loading(queryVideoIntro);
    startTimer();
  }

  void startTimer() {
    if (disposed) return;
    if (_needsOnlineTotal) {
      queryOnlineTotal();
      timer ??= Timer.periodic(const Duration(seconds: 10), (Timer timer) {
        if (disposed) {
          cancelTimer();
          return;
        }
        queryOnlineTotal();
      });
    }
  }

  @override
  void cancelTimer() {
    requests.invalidate(.online);
    timer?.cancel();
    timer = null;
  }

  // 查看同时在看人数
  Future<void> queryOnlineTotal() async {
    if (disposed || !_needsOnlineTotal) {
      return;
    }
    final current = requests.begin(.online);
    final result = await VideoHttp.onlineTotal(
      aid: aid,
      bvid: bvid,
      cid: cid.value,
    );
    if (result case Success(:final response)
        when current() && _needsOnlineTotal) {
      total.value = response;
    }
  }

  /// 子类覆写以释放自身持有的资源（如 ValueNotifier / ScrollController）。
  @protected
  void disposeIntroResources() {}

  @override
  void release() {
    cancelTimer();
    disposeIntroResources();
    super.release();
  }

  @override
  Object? get reactionOwner => videoDetailCtr.sourceRevision;

  @override
  Object? get coinTarget => reactionOwner == null || getStat() == null
      ? null
      : videoDetailCtr.sourceRevision;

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
      SmartDialog.showToast(
        tr('pages.common.common_intro_controller.showtoast_b95df5a5'),
      );
      reactions.paid(choice.count, like: choice.like);
    } else {
      res.toast();
    }
  }

  Future<void> queryVideoTags() async {
    if (disposed) return;
    final current = requests.begin(.tags);
    final result = await UserHttp.videoTags(bvid: bvid, cid: cid.peek());
    if (current()) videoTags.value = result.dataOrNull;
  }

  Future<void> viewLater() => requests.run(.watchLater, (current) async {
    final before = hasLater.peek();
    final res = await (before
        ? removeFromWatchLater(aids: aid, active: current)
        : addToWatchLater(bvid: bvid, active: current));
    if (res.isSuccess && current()) hasLater.value = !before;
  });
}
