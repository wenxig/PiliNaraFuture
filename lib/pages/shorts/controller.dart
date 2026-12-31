import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

/// Shorts 流控制器。
///
/// 取 App 端推荐并按推荐顺序展示，不按视频宽高筛选。
class ShortsController {
  final ListSignal<ShortsVideo> items = ListSignal(<ShortsVideo>[]);
  final Signal<bool> loading = signal(false);
  final Signal<String?> message = Signal<String?>(null);
  final Signal<int> activeIndex = signal(0);

  bool _disposed = false;

  void dispose() => _disposed = true;

  int _freshIdx = 0;
  bool _initialDone = false;
  String? _initialBvid;
  int? _initialAid;
  String? _initialTitle;
  String? _initialCover;

  /// 一轮最多翻几页推荐，避免推荐结果为空时空转。
  static const int _maxRounds = 3;

  void setInitial({String? bvid, int? aid, String? title, String? cover}) {
    _initialBvid = bvid;
    _initialAid = aid;
    _initialTitle = title;
    _initialCover = cover;
  }

  Future<void> init() async {
    if (_initialDone) return;
    _initialDone = true;
    final bvid = _initialBvid;
    if (bvid != null && bvid.isNotEmpty) {
      final aid = _initialAid ?? IdUtils.bv2av(bvid);
      items.add(
        ShortsVideo(
          bvid: bvid,
          aid: aid,
          cid: null,
          title: _initialTitle ?? tr('pages.shorts.controller.title_c20f7618'),
          cover: _initialCover ?? '',
          duration: 0,
        ),
      );
    }
    await loadMore();
  }

  Future<void> loadMore() async {
    if (_disposed || loading.value) return;
    loading.value = true;
    message.value = null;
    try {
      var added = 0;
      for (var round = 0; added == 0 && round < _maxRounds; round++) {
        final res = await VideoHttp.rcmdVideoListApp(freshIdx: _freshIdx);
        if (_disposed) return;
        _freshIdx++;
        final List<RcmdVideoItemAppModel> candidates = switch (res) {
          Success(:final response) =>
            response
                .where(
                  (e) =>
                      e.goto == 'av' &&
                      (e.bvid?.isNotEmpty ?? false) &&
                      !items.any((i) => i.bvid == e.bvid),
                )
                .toList(),
          _ => <RcmdVideoItemAppModel>[],
        };
        if (candidates.isEmpty) continue;

        for (final e in candidates) {
          if (items.any((item) => item.bvid == e.bvid)) continue;
          items.add(
            ShortsVideo(
              bvid: e.bvid!,
              aid: e.aid ?? IdUtils.bv2av(e.bvid!),
              cid: e.cid,
              title: e.title,
              cover: e.cover ?? '',
              duration: e.duration,
            ),
          );
          added++;
        }
      }
      if (items.isEmpty) {
        message.value = tr('pages.shorts.controller.label_1f0c4f7d');
      }
    } catch (e) {
      message.value = tr('pages.shorts.controller.label_e86014ba', [e]);
    } finally {
      loading.value = false;
    }
  }

  Future<void> refresh() async {
    if (_disposed || loading.value) return;
    items.clear();
    _freshIdx = 0;

    activeIndex.value = 0;
    await loadMore();
  }

  /// 视频无法播放时移出列表并自动滑到下一条。
  void reject(String bvid, {String? reason}) {
    final idx = items.indexWhere((e) => e.bvid == bvid);
    if (idx == -1) return;
    items.removeAt(idx);
    if (activeIndex.value >= items.length) {
      activeIndex.value = items.isEmpty ? 0 : items.length - 1;
    }
    if (items.length <= 2) loadMore();
  }

  void onPageChanged(int i) {
    activeIndex.value = i;
    if (i >= items.length - 2) loadMore();
  }
}
