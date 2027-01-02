import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/discovery/data/feed.dart';
import 'package:pilinarafuture/features/discovery/data/preferences.dart';
import 'package:pilinarafuture/features/shorts/application/feed.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef ShortPageReader =
    Future<LoadingState<List<RcmdVideoItemAppModel>>> Function(
      int index,
      CancelToken token,
    );

Future<LoadingState<List<RcmdVideoItemAppModel>>> _fetchPage(
  int index,
  CancelToken token,
) => DiscoveryFeed.app(
  freshIdx: index,
  rules: discoveryPreferences.rules,
  token: token,
);

/// The route may remain mounted as a hidden home tab. Keep its active clip,
/// but never apply work that belongs to a previous feed or account.
class ShortsController extends ViewModel {
  ShortsController({this.read = _fetchPage});
  final ShortPageReader read;
  final items = ListSignal(<ShortsVideo>[]);
  final loading = signal(false);
  final message = signal<String?>(null);
  final activeIndex = signal(0);
  final _requests = RequestSlot();
  final _account = activeAccounts.roleRevision(.recommend);
  bool _entered = false;
  bool _visible = false;
  bool _needsPage = false;
  ShortQueue _queue = ShortQueue();
  int _revision = 0;
  int get revision => _revision;

  @override
  void initialize() {
    super.initialize();
    _account.addListener(_reset);
  }

  @override
  void release() {
    _account.removeListener(_reset);
    _requests.close();
    super.release();
  }

  Future<void> activate({
    String? bvid,
    int? aid,
    String? title,
    String? cover,
  }) {
    if (disposed) return Future.value();
    _visible = true;
    if (!_entered) {
      _entered = true;
      if (bvid != null && bvid.isNotEmpty) {
        final clip = _queue.initial(
          bvid,
          aid,
          title ?? tr('pages.shorts.controller.title_c20f7618'),
          cover,
        );
        if (clip != null) items.add(clip);
      }
      return loadMore();
    }
    if (_needsPage) return loadMore();
    return _requests.pending ?? Future.value();
  }

  void pause() {
    _visible = false;
    if (!_requests.busy) return;
    _requests.invalidate();
    _needsPage = true;
    loading.value = false;
  }

  void _reset() {
    if (!_entered || disposed) return;
    refresh();
  }

  Future<void> refresh() {
    if (disposed) return Future.value();
    _requests.invalidate();
    _queue = ShortQueue();
    _revision++;
    activeIndex.value = 0;
    message.value = null;
    items.clear();
    return loadMore();
  }

  Future<void> loadMore() {
    if (disposed) return Future.value();
    if (!_visible) {
      _needsPage = true;
      return Future.value();
    }
    _needsPage = false;
    return _requests.run(_load);
  }

  Future<void> _load(ReadAttempt attempt) async {
    loading.value = true;
    message.value = null;
    try {
      // Retain the three-page limit for filtered or repeated responses.
      for (var round = 0; round < 3; round++) {
        final result = await observeLoad(
          Operation.recommendationApp,
          () => read(_queue.next, attempt.token),
        );
        if (!attempt.current || disposed) return;
        if (result case Failure failure) {
          if (failure.kind != FailureKind.cancelled) {
            message.value = failure.errMsg ?? tr('http.response.invalid');
          }
          return;
        }
        final fresh = _queue.append(result.data);
        if (fresh.isEmpty) continue;
        items.addAll(fresh);
        return;
      }
      message.value = tr('discovery.noNew');
    } catch (_) {
      if (attempt.current && !disposed) {
        message.value = tr('http.response.invalid');
      }
    } finally {
      if (attempt.current && !disposed) loading.value = false;
    }
  }

  bool owns(ShortsVideo video) {
    final index = activeIndex.peek();
    return !disposed &&
        index >= 0 &&
        index < items.length &&
        identical(items[index], video);
  }

  bool reject(ShortsVideo video) {
    if (disposed) return false;
    final idx = items.indexWhere((item) => identical(item, video));
    if (idx < 0) return false;
    final old = activeIndex.peek();
    items.removeAt(idx);
    activeIndex.value = items.isEmpty
        ? 0
        : (idx < old ? old - 1 : old).clamp(0, items.length - 1);
    if (items.length <= 2) loadMore();
    return true;
  }

  void onPageChanged(int index) {
    if (disposed || index < 0 || index >= items.length) return;
    activeIndex.value = index;
    if (index >= items.length - 2) loadMore();
  }
}
