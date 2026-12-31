import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/presentation/actions.dart';
import 'package:pilinarafuture/features/people/presentation/following.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/request_utils.dart';

class ShortsMeta {
  VideoDetailData? detail;
  String get name => detail?.owner?.name ?? '';
  String? get face => detail?.owner?.face;
  int? get mid => detail?.owner?.mid;
  String get desc => detail?.desc ?? '';
  int? get cid => detail?.cid;
  int like = 0;
  int favorite = 0;
  int reply = 0;
  int share = 0;
  int view = 0;
  bool liked = false;
  bool followed = false;
}

/// 一条 Shorts 的互动状态。
///
/// 全部复用项目里已有的 B 站接口，底层 lib/http/ 零改动。
/// 点赞 / 收藏 / 关注先查登录态，未登录只提示不做请求。
class ShortsInteraction extends ChangeNotifier with FavMixin {
  ShortsInteraction(this.video);

  final ShortsVideo video;
  bool _disposed = false;

  @override
  bool get favoriteActive => !_disposed;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  final ShortsMeta meta = ShortsMeta();

  void applyDetail(VideoDetailData d) {
    final stat = d.stat;
    meta
      ..detail = d
      ..like = stat?.like ?? 0
      ..favorite = stat?.favorite ?? 0
      ..reply = stat?.reply ?? 0
      ..share = stat?.share ?? 0
      ..view = stat?.view ?? 0;
    notifyListeners();
  }

  Future<void> loadRelation() async {
    final owner = activeAccounts.main;
    if (_disposed || !owner.isLogin) return;
    try {
      final res = await VideoHttp.videoRelation(bvid: video.bvid);
      if (_disposed || !identical(owner, activeAccounts.main)) return;
      if (res case Success(:final response)) {
        hasFav.value = response.favorite ?? false;
        meta
          ..liked = response.like ?? false
          ..followed = response.attention ?? false;
        notifyListeners();
      }
    } catch (_) {}
  }

  bool _login() {
    if (!activeAccounts.main.isLogin) {
      SmartDialog.showToast(tr('pages.shorts.interaction.showtoast_da0f191d'));
      return false;
    }
    return true;
  }

  Future<bool> toggleLike() async {
    if (_disposed || !_login()) return false;
    final owner = activeAccounts.main;
    final next = !meta.liked;
    if (!await RequestUtils.setVideoLike(video.bvid, next)) return false;
    if (_disposed || !identical(owner, activeAccounts.main)) return false;
    meta
      ..liked = next
      ..like = (meta.like + (next ? 1 : -1)).clamp(0, 1 << 31);
    notifyListeners();
    return true;
  }

  /// 双击点赞：只负责「补赞」，已经赞过就只播动画。
  Future<bool> likeIfNeeded() async {
    if (meta.liked) return true;
    return toggleLike();
  }

  @override
  final Signal<bool> hasFav = Signal<bool>(false);

  @override
  (Object, int) get getFavRidType => (video.aid, 2);

  @override
  void updateFavCount(int count) {
    meta.favorite = (meta.favorite + count).clamp(0, 1 << 31);
    notifyListeners();
  }

  Future<void> follow(BuildContext context) async {
    if (_disposed || !_login() || meta.followed) return;
    final owner = activeAccounts.main;
    final mid = meta.mid;
    if (mid == null) {
      SmartDialog.showToast(tr('pages.shorts.interaction.showtoast_e26fcafb'));
      return;
    }
    await editFollowing(
      context: context,
      mid: mid,
      isFollow: false,
      onChanged: (status) {
        if (_disposed || !identical(owner, activeAccounts.main)) return;
        meta.followed = status.followed;
        notifyListeners();
      },
    );
  }

  void setReplyCount(int count) {
    if (count < 0 || count == meta.reply) return;
    meta.reply = count;
    notifyListeners();
  }

  void bumpShare() {
    meta.share += 1;
    notifyListeners();
  }
}
