import 'package:pilinarafuture/pages/shorts/controller.dart';
import 'package:pilinarafuture/pages/shorts/item.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// Shorts 模式：全屏竖向翻页，只刷竖屏视频。
///
/// 「不会刷到横屏」由三层保证（详见 lib/utils/shorts_gate.dart）：
///   ① 入口只有明确竖屏才自动切进来
///   ② 列表里每一条都经过服务端 dimension 确认
///   ③ 播放器给出真实宽高后再判一次，横屏立刻踢出并自动滑下一条
///
/// 顶部标识 / 静音 / 设置由每条 [ShortsItem] 自己绘制，这里只负责翻页。
class ShortsPage extends StatefulWidget {
  const ShortsPage({
    super.key,
    this.active = true,
    this.initialBvid,
    this.initialAid,
    this.initialTitle,
    this.initialCover,
  });

  final bool active;
  final String? initialBvid;
  final int? initialAid;
  final String? initialTitle;
  final String? initialCover;

  @override
  State<ShortsPage> createState() => _ShortsPageState();
}

class _ShortsPageState extends State<ShortsPage> with WidgetsBindingObserver {
  bool _foreground =
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused;
  late final ShortsController _c;
  final PageController _page = PageController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c = ShortsController();
    _c.setInitial(
      bvid: widget.initialBvid,
      aid: widget.initialAid,
      title: widget.initialTitle,
      cover: widget.initialCover,
    );
    if (widget.active) _c.init();
  }

  @override
  void didUpdateWidget(ShortsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _c.init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active != _foreground) setState(() => _foreground = active);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.dispose();
    _page.dispose();
    super.dispose();
  }

  void _onReject(String bvid, {String? reason}) {
    if (!mounted) return;
    _c.reject(bvid, reason: reason);
    final maxIdx = _c.items.isEmpty ? 0 : _c.items.length - 1;
    final idx = _c.activeIndex.value.clamp(0, maxIdx).toInt();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_page.hasClients) _page.jumpToPage(idx);
    });
    SmartDialog.showToast('已拦下横屏：${reason ?? '尺寸不符'}');
  }

  @override
  Widget build(BuildContext context) {
    final visible =
        _foreground &&
        widget.active &&
        (ModalRoute.isCurrentOf(context) ?? true);
    return Stack(
      children: [
        Positioned.fill(
          child: Material(
            color: Colors.black,
            child: Obx(() {
              final items = _c.items.toList();
              final active = _c.activeIndex.value;
              if (items.isEmpty) {
                return Center(
                  child: _c.loading.value
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const CircularProgressIndicator(),
                            const SizedBox(height: 14),
                            const Text(
                              '正在筛出竖屏视频…',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton.icon(
                              onPressed: () => _c.showSettingsFromItem(context),
                              icon: const Icon(Icons.tune_outlined, size: 16),
                              label: const Text('Shorts 设置'),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.smart_display_outlined,
                              size: 48,
                              color: Colors.white54,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Shorts · 仅竖屏',
                              style: TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _c.message.value ?? '暂时没有可确认的竖屏视频',
                              style: const TextStyle(color: Colors.white54),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _c.refresh,
                              child: const Text('换一批'),
                            ),
                            const SizedBox(height: 6),
                            TextButton.icon(
                              onPressed: () => _c.showSettingsFromItem(context),
                              icon: const Icon(Icons.tune_outlined, size: 16),
                              label: const Text('Shorts 设置'),
                            ),
                          ],
                        ),
                );
              }
              return PageView.builder(
                controller: _page,
                scrollDirection: Axis.vertical,
                itemCount: items.length,
                onPageChanged: _c.onPageChanged,
                itemBuilder: (context, i) => ShortsItem(
                  key: ValueKey(items[i].bvid),
                  video: items[i],
                  isActive: visible && active == i,
                  onReject: _onReject,
                  controller: _c,
                ),
              );
            }),
          ),
        ),
        if (ModalRoute.of(context)?.settings.name == '/shorts' ||
            widget.initialBvid != null)
          const SafeArea(
            child: Material(
              type: MaterialType.transparency,
              child: BackButton(color: Colors.white),
            ),
          ),
      ],
    );
  }
}
