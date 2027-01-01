import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/discovery/data/feed.dart';
import 'package:pilinarafuture/features/discovery/presentation/session.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

typedef RelatedItems = List<HotVideoItemModel>?;

/// The detail page, full-screen picker and autoplay use the same list. The
/// playback owner (including PiP) releases it when the session ends.
final class RelatedVideos extends ListPageModel<RelatedItems, HotVideoItemModel>
    with RecommendationSession {
  RelatedVideos(this._bvid, {this._load = DiscoveryFeed.related});
  String _bvid;
  final Future<LoadingState<RelatedItems>> Function({
    required String bvid,
    required CancelToken? token,
  })
  _load;
  Object? _next;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<LoadingState<RelatedItems>> customGetData() =>
      _load(bvid: _bvid, token: pageRead.token);

  Future<void> switchTo(String bvid) {
    if (disposed || bvid == _bvid) return pageRead.pending ?? Future.value();
    _bvid = bvid;
    return replaceQuery();
  }

  @override
  Future<void> replaceQuery() {
    _next = null;
    return super.replaceQuery();
  }

  /// Return true only if playback has already changed synchronously.
  bool playFirst({
    required bool Function() active,
    required void Function(HotVideoItemModel) play,
    required void Function() empty,
  }) {
    if (disposed || !active()) return false;
    bool select() {
      final state = loadingState.peek();
      if (state case Success(:final response)) {
        final first = response?.firstOrNull;
        if (first == null) {
          empty();
          return false;
        }
        play(first);
        return true;
      }
      return false;
    }

    final pending = pageRead.pending;
    if (pending == null) return select();
    final ticket = _next = Object();
    pending.then((_) {
      if (disposed || !identical(_next, ticket)) return;
      _next = null;
      if (active()) select();
    });
    return false;
  }

  @override
  void release() {
    _next = null;
    super.release();
  }
}
