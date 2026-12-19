import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/loading_state.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

class ShortsMeta {
  String name = '';
  String? face;
  int? mid;
  String desc = '';
  int like = 0;
  int favorite = 0;
  int reply = 0;
  int share = 0;
  int view = 0;
  bool liked = false;
  bool faved = false;
  bool followed = false;
  int? cid;
  int duration = 0;
}

/// 一条 Shorts 的互动状态。
///
/// 全部复用项目里已有的 B 站接口，底层 lib/http/ 零改动。
/// 点赞 / 收藏 / 关注先查登录态，未登录只提示不做请求。
class ShortsInteraction extends ChangeNotifier {
  ShortsInteraction(this.video);

  final ShortsVideo video;
  final ShortsMeta meta = ShortsMeta();

  void applyDetail(VideoDetailData d) {
    final stat = d.stat;
    meta
      ..name = d.owner?.name ?? ''
      ..face = d.owner?.face
      ..mid = d.owner?.mid
      ..desc = d.desc ?? ''
      ..cid = d.cid
      ..duration = d.duration ?? 0
      ..like = stat?.like ?? 0
      ..favorite = stat?.favorite ?? 0
      ..reply = stat?.reply ?? 0
      ..share = stat?.share ?? 0
      ..view = stat?.view ?? 0;
    notifyListeners();
  }

  Future<void> loadRelation() async {
    if (!Accounts.main.isLogin) return;
    try {
      final res = await VideoHttp.videoRelation(bvid: video.bvid);
      if (res case Success(:final response)) {
        meta
          ..liked = response.like ?? false
          ..faved = response.favorite ?? false
          ..followed = response.attention ?? false;
        notifyListeners();
      }
    } catch (_) {}
  }

  bool _login() {
    if (!Accounts.main.isLogin) {
      SmartDialog.showToast(tr('pages.shorts.interaction.showtoast_da0f191d'));
      return false;
    }
    return true;
  }

  Future<bool> toggleLike() async {
    if (!_login()) return false;
    final next = !meta.liked;
    final res = await VideoHttp.likeVideo(bvid: video.bvid, type: next);
    if (res.isSuccess) {
      meta
        ..liked = next
        ..like = (meta.like + (next ? 1 : -1)).clamp(0, 1 << 31).toInt();
      notifyListeners();
      SmartDialog.showToast(
        next
            ? tr('pages.shorts.interaction.showtoast_c903960e')
            : tr('pages.shorts.interaction.showtoast_3ab399c7'),
      );
      return true;
    }
    res.toast();
    return false;
  }

  /// 双击点赞：只负责「补赞」，已经赞过就只播动画。
  Future<bool> likeIfNeeded() async {
    if (meta.liked) return true;
    return toggleLike();
  }

  Future<bool> toggleFav() async {
    if (!_login()) return false;
    final next = !meta.faved;
    final folderId = await _folderId();
    if (folderId == null) {
      SmartDialog.showToast(tr('pages.shorts.interaction.showtoast_c8574eee'));
      return false;
    }
    final res = await FavHttp.favVideo(
      resources: '${video.aid}:2',
      addIds: next ? folderId.toString() : null,
      delIds: next ? null : folderId.toString(),
    );
    if (res.isSuccess) {
      meta
        ..faved = next
        ..favorite = (meta.favorite + (next ? 1 : -1))
            .clamp(0, 1 << 31)
            .toInt();
      notifyListeners();
      SmartDialog.showToast(
        next
            ? tr('pages.shorts.interaction.showtoast_9e68c7a6')
            : tr('pages.shorts.interaction.showtoast_7fa7b63b'),
      );
      return true;
    }
    res.toast();
    return false;
  }

  Future<int?> _folderId() async {
    final res = await FavHttp.allFavFolders(Accounts.main.mid);
    if (res case Success(:final response)) {
      final list = response.list;
      if (list != null && list.isNotEmpty) {
        return list.first.id;
      }
    }
    return null;
  }

  Future<bool> toggleFollow() async {
    if (!_login()) return false;
    final mid = meta.mid;
    if (mid == null) {
      SmartDialog.showToast(tr('pages.shorts.interaction.showtoast_e26fcafb'));
      return false;
    }
    final next = !meta.followed;
    final res = await VideoHttp.relationMod(
      mid: mid,
      act: next ? 1 : 2,
      reSrc: 11,
    );
    if (res.isSuccess) {
      meta.followed = next;
      notifyListeners();
      SmartDialog.showToast(
        next
            ? tr('pages.shorts.interaction.showtoast_abf555e5')
            : tr('pages.shorts.interaction.showtoast_07fa3b45'),
      );
      return true;
    }
    res.toast();
    return false;
  }

  void bumpReply() {
    meta.reply += 1;
    notifyListeners();
  }

  void bumpShare() {
    meta.share += 1;
    notifyListeners();
  }
}
