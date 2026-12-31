import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/shorts/controller.dart';
import 'package:pilinarafuture/pages/shorts/item.dart';

/// Shorts 模式：全屏竖向翻页播放推荐视频。
class ShortsPage extends StatefulWidget {
  const ShortsPage({
    super.key,
    this.active = true,
    this.initialBvid,
    this.initialAid,
    this.initialTitle,
    this.initialCover,
    this.coverTag,
  });

  final bool active;
  final String? initialBvid;
  final int? initialAid;
  final String? initialTitle;
  final String? initialCover;
  final String? coverTag;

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
    SmartDialog.showToast(
      tr('pages.shorts.view.showtoast_93f9a0eb', [
        reason ?? tr('pages.shorts.view.argument_20cca83d'),
      ]),
    );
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
            child: SignalBuilder(
              builder: (_) {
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
                              Text(
                                tr('pages.shorts.view.text_5925013f'),
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 10),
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
                              Text(
                                tr('pages.shorts.view.text_3c784a16'),
                                style: const TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _c.message.value ??
                                    tr('pages.shorts.view.text_93cb0388'),
                                style: const TextStyle(color: Colors.white54),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: _c.refresh,
                                child: Text(
                                  tr('pages.shorts.view.text_36adbef6'),
                                ),
                              ),
                              const SizedBox(height: 6),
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
              },
            ),
          ),
        ),
        if (widget.coverTag case final tag?
            when !MediaQuery.disableAnimationsOf(context) &&
                Get.defaultTransition != Transition.noTransition)
          Positioned.fill(
            child: SignalBuilder(
              builder: (_) {
                final initial =
                    _c.activeIndex.value == 0 &&
                    _c.items.firstOrNull?.bvid == widget.initialBvid;
                return initial
                    ? playerCoverTarget(tag)
                    : const SizedBox.shrink();
              },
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
