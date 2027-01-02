import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/pages/shorts/controller.dart';
import 'package:pilinarafuture/pages/shorts/item.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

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

class _ShortsPageState extends State<ShortsPage>
    with WidgetsBindingObserver, ModelOwner {
  bool _foreground =
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused;
  late final ShortsController _c;
  final PageController _page = PageController(keepPage: false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c = own(ShortsController());
    _syncActivity();
  }

  void _syncActivity() {
    if (_foreground && widget.active) {
      _c.activate(
        bvid: widget.initialBvid,
        aid: widget.initialAid,
        title: widget.initialTitle,
        cover: widget.initialCover,
      );
    } else {
      _c.pause();
    }
  }

  @override
  void didUpdateWidget(ShortsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) _syncActivity();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active == _foreground) return;
    setState(() => _foreground = active);
    _syncActivity();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _page.dispose();
    super.dispose();
  }

  void _onReject(ShortsVideo item, {String? reason}) {
    if (!mounted || !_c.reject(item)) return;
    final revision = _c.revision;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          revision == _c.revision &&
          _page.hasClients &&
          _c.items.isNotEmpty) {
        _page.jumpToPage(_c.activeIndex.peek());
      }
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
                final items = _c.items.toList(growable: false);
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
                                onPressed: _c.loadMore,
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
                  key: ValueKey(_c.revision),
                  controller: _page,
                  scrollDirection: Axis.vertical,
                  itemCount: items.length,
                  onPageChanged: _c.onPageChanged,
                  findChildIndexCallback: (key) {
                    if (key is! ObjectKey) return null;
                    final index = items.indexWhere(
                      (item) => identical(item, key.value),
                    );
                    return index < 0 ? null : index;
                  },
                  itemBuilder: (context, i) {
                    final video = items[i];
                    return SignalBuilder(
                      key: ObjectKey(video),
                      builder: (_) => ShortsItem(
                        video: video,
                        isActive: visible && _c.activeIndex.value == i,
                        onReject: (_, {reason}) =>
                            _onReject(video, reason: reason),
                        controller: _c,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 48,
          right: 48,
          child: SafeArea(
            bottom: false,
            child: SignalBuilder(
              builder: (_) {
                if (_c.message.value == null ||
                    _c.items.isEmpty ||
                    _c.activeIndex.value != _c.items.length - 1) {
                  return const SizedBox.shrink();
                }
                return Center(
                  child: FilledButton.tonalIcon(
                    onPressed: _c.loadMore,
                    icon: const Icon(Icons.refresh_outlined),
                    label: Text(tr('pagination.resume')),
                  ),
                );
              },
            ),
          ),
        ),
        if (widget.coverTag case final tag? when pageMotionEnabled(context))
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
