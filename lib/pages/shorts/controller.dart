import 'package:pilinarafuture/http/loading_state.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/shorts_gate.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// Shorts 流控制器。
///
/// 取 App 端推荐 → 逐条向服务端确认 dimension → **只有确认竖屏的才入列**。
/// 横屏 / 未知 / 请求失败 / 非 av 卡片一律丢弃。
class ShortsController {
  final RxList<ShortsVideo> items = <ShortsVideo>[].obs;
  final RxBool loading = false.obs;
  final RxnString message = RxnString();
  final RxInt activeIndex = 0.obs;

  bool _disposed = false;

  void dispose() => _disposed = true;

  int _freshIdx = 0;
  bool _initialDone = false;
  String? _initialBvid;
  int? _initialAid;
  String? _initialTitle;
  String? _initialCover;

  /// 一次最多确认多少条（并发受限，避免风控）。
  static const int _batchSize = 4;

  /// 一轮最多翻几页推荐，防止竖屏太少时空转。
  static const int _maxRounds = 3;

  void setInitial({
    String? bvid,
    int? aid,
    String? title,
    String? cover,
  }) {
    _initialBvid = bvid;
    _initialAid = aid;
    _initialTitle = title;
    _initialCover = cover;
  }

  Future<void> init() async {
    if (_initialDone) return;
    _initialDone = true;
    await _confirmInitial();
    await loadMore();
  }

  /// 从详情页自动切过来的首领条目，同样要过确认闸门。
  Future<void> _confirmInitial() async {
    final bvid = _initialBvid;
    if (bvid == null || bvid.isEmpty) return;
    if (!await ShortsGate.confirm(bvid) || _disposed) return;
    final aid = _initialAid ?? IdUtils.bv2av(bvid);
    items.add(
      ShortsVideo(
        bvid: bvid,
        aid: aid,
        cid: null,
        title: _initialTitle ?? '竖屏视频',
        cover: _initialCover ?? '',
        duration: 0,
      ),
    );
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

        for (var i = 0; i < candidates.length; i += _batchSize) {
          final batch = candidates.skip(i).take(_batchSize).toList();
          final checks = await Future.wait<bool>(
            <Future<bool>>[
              for (final e in batch) ShortsGate.confirm(e.bvid!),
            ],
            eagerError: false,
          );
          if (_disposed) return;
          for (var j = 0; j < batch.length; j++) {
            if (!checks[j] || items.any((item) => item.bvid == batch[j].bvid))
              continue;
            final e = batch[j];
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
          // 攒够一屏就先渲染，剩下的等滑到底再取
          if (added >= 6) break;
        }
      }
      if (items.isEmpty) {
        message.value = '本轮推荐里没有可确认的竖屏视频，下拉重试';
      }
    } catch (e) {
      message.value = '加载失败：$e';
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

  /// 横屏被运行时闸拦下 / 播放失败 → 立刻踢出列表，自动滑下一条。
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

  /// 设置面板：页面顶部和单条 item 顶部共用同一份实现。
  void showSettingsFromItem(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      builder: (ctx) {
        bool enabled = ShortsGate.autoEnabled;
        return StatefulBuilder(
          builder: (ctx, setSheet) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Shorts 设置',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
                SwitchListTile(
                  value: enabled,
                  title: const Text(
                    '竖屏视频自动进入 Shorts',
                    style: TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    enabled
                        ? '已开启：点竖屏视频直接进 Shorts 上下滑'
                        : '预设关闭：竖屏视频仍走普通详情页（以前的模式）',
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                  onChanged: (v) {
                    ShortsGate.setAutoEnabled(v);
                    enabled = v;
                    setSheet(() {});
                    SmartDialog.showToast(
                      v ? '已开启：竖屏自动进入 Shorts' : '已恢复以前的模式：普通详情页',
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        enabled
                            ? Icons.smart_display_outlined
                            : Icons.history_outlined,
                        size: 14,
                        color: Colors.white38,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        enabled ? '当前：自动进入 Shorts' : '当前：保留以前的模式（预设）',
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.refresh_outlined,
                    color: Colors.white70,
                  ),
                  title: const Text(
                    '换一批（重新筛竖屏）',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Get.back();
                    refresh();
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}
