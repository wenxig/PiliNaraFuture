import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/action_scope.dart';
import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/presentation/actions.dart';
import 'package:pilinarafuture/features/people/presentation/following.dart';
import 'package:pilinarafuture/features/video/application/reactions.dart';
import 'package:pilinarafuture/features/video/data/like.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_relation/data.dart';
import 'package:pilinarafuture/state/signals.dart';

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
  ShortsInteraction(
    this.video, {
    this.read = VideoHttp.videoRelation,
    this.writeLike = sendVideoLike,
  }) {
    _main.addListener(_accountChanged);
  }
  final Future<LoadingState<VideoRelation>> Function({
    required String bvid,
    CancelToken? cancelToken,
  })
  read;
  final Future<LoadingState<ReactionReceipt>> Function(String bvid, bool liked)
  writeLike;
  final _main = activeAccounts.mainRevision;
  final _relation = RequestSlot();
  final _like = InFlight<int, bool>();
  late final _follow = ActionScope<int>(() => _disposed ? null : _main.value);
  bool _active = false;
  int _likeVersion = 0, _favVersion = 0, _followVersion = 0;

  void _accountChanged() {
    _relation.invalidate();
    hasFav.value = false;
    meta
      ..liked = false
      ..followed = false;
    notifyListeners();
    if (_active) loadRelation();
  }

  void pause() {
    _active = false;
    _relation.invalidate();
  }

  final ShortsVideo video;
  bool _disposed = false;

  @override
  bool get favoriteActive => !_disposed;

  @override
  void dispose() {
    _disposed = true;
    _main.removeListener(_accountChanged);
    _relation.close();
    super.dispose();
  }

  final ShortsMeta meta = ShortsMeta();

  void applyDetail(VideoDetailData d) {
    if (_disposed) return;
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

  Future<void> loadRelation() {
    if (_disposed) return Future.value();
    _active = true;
    if (!activeAccounts.main.isLogin) return Future.value();
    return _relation.run((attempt) async {
      final liked = _likeVersion;
      final followed = _followVersion;
      final favorite = _favVersion;
      try {
        final res = await read(bvid: video.bvid, cancelToken: attempt.token);
        if (!attempt.current) return;
        if (res case Success(:final response)) {
          if (favorite == _favVersion) {
            hasFav.value = response.favorite ?? false;
          }
          if (liked == _likeVersion) meta.liked = response.like ?? false;
          if (followed == _followVersion) {
            meta.followed = response.attention ?? false;
          }
          notifyListeners();
        }
      } catch (_) {
        // Relationship metadata is optional and cannot prevent playback.
      }
    });
  }

  bool _login() {
    if (!activeAccounts.main.isLogin) {
      SmartDialog.showToast(tr('pages.shorts.interaction.showtoast_da0f191d'));
      return false;
    }
    return true;
  }

  Future<bool> toggleLike() {
    if (_disposed || !_login()) return Future.value(false);
    final owner = _main.value;
    return _like.run(owner, () async {
      final next = !meta.liked;
      final result = await writeLike(video.bvid, next);
      if (_disposed || owner != _main.value) return false;
      if (result case Success(:final response)) {
        if (response.message case final message?) {
          SmartDialog.showToast(message);
        }
      } else {
        result.toast();
        return false;
      }
      _likeVersion++;
      meta
        ..liked = next
        ..like = (meta.like + (next ? 1 : -1)).clamp(0, 1 << 31);
      notifyListeners();
      return true;
    });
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
    if (_disposed) return;
    _favVersion++;
    meta.favorite = (meta.favorite + count).clamp(0, 1 << 31);
    notifyListeners();
  }

  Future<void> follow(BuildContext context) async {
    if (_disposed || !_login() || meta.followed) return;
    final mid = meta.mid;
    if (mid == null) {
      SmartDialog.showToast(tr('pages.shorts.interaction.showtoast_e26fcafb'));
      return;
    }
    await _follow.run(
      mid,
      (current) => editFollowing(
        context: context,
        mid: mid,
        isFollow: false,
        onChanged: (status) {
          if (!current()) return;
          _followVersion++;
          meta.followed = status.followed;
          notifyListeners();
        },
      ),
    );
  }

  void setReplyCount(int count) {
    if (_disposed || count < 0 || count == meta.reply) return;
    meta.reply = count;
    notifyListeners();
  }

  void bumpShare() {
    if (_disposed) return;
    meta.share += 1;
    notifyListeners();
  }
}
