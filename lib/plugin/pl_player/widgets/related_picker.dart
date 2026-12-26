import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';

class RelatedPicker extends StatefulWidget {
  const RelatedPicker({
    super.key,
    required this.items,
    required this.controlsVisible,
    required this.onOpen,
    required this.onSelect,
  });

  // 右侧控件需避开露出的封面和箭头。
  static double handleWidth(double height) =>
      (height * .16).clamp(34.0, 72.0) + 18;

  final List<HotVideoItemModel> items;
  final bool controlsVisible;
  final VoidCallback onOpen;
  final ValueChanged<HotVideoItemModel> onSelect;

  @override
  State<RelatedPicker> createState() => RelatedPickerState();
}

class RelatedPickerState extends State<RelatedPicker>
    with TickerProviderStateMixin {
  late final _pull = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    reverseDuration: const Duration(milliseconds: 180),
  );
  bool get isOpen => !_slide.isDismissed;

  @override
  void dispose() {
    _pull.dispose();
    _slide.dispose();
    super.dispose();
  }

  void _open() {
    _pull.reset();
    _slide.animateTo(1, curve: Curves.easeOutQuart);
    widget.onOpen();
  }

  void _close() => _slide.animateBack(0, curve: Curves.easeInOutCubic);

  bool _onScroll(ScrollUpdateNotification event) {
    // 只响应手指继续右拉，避免惯性越界或回弹误关。
    final metrics = event.metrics;
    if (event.depth == 0 &&
        (event.dragDetails?.delta.dx ?? 0) > 0 &&
        metrics.minScrollExtent - metrics.pixels >= 56 &&
        _slide.status != AnimationStatus.reverse) {
      _close();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final cardHeight = (height * .295).clamp(92.0, 148.0);
        final previewHeight = (height * .23).clamp(58.0, 104.0);
        final previewWidth = previewHeight * 16 / 9;
        final peek = RelatedPicker.handleWidth(height) - 18;
        final travel = previewWidth - peek + 8;
        final bottom = math.max(8.0, MediaQuery.viewPaddingOf(context).bottom);
        return AnimatedBuilder(
          animation: _slide,
          child: SizedBox(
            height: cardHeight,
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: _onScroll,
              child: ListView.separated(
                primary: false,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: widget.items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final item = widget.items[index];
                  return GestureDetector(
                    onTap: () {
                      _close();
                      widget.onSelect(item);
                    },
                    child: _RelatedCard(item: item, height: cardHeight),
                  );
                },
              ),
            ),
          ),
          builder: (context, list) {
            if (!isOpen) {
              return AnimatedBuilder(
                animation: _pull,
                child: Semantics(
                  label: tr('video.tab.related'),
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _open,
                    dragStartBehavior: DragStartBehavior.down,
                    onHorizontalDragUpdate: (details) {
                      _pull.value -= details.delta.dx / travel;
                    },
                    onHorizontalDragCancel: () =>
                        _pull.animateBack(0, curve: Curves.easeOutQuart),
                    onHorizontalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity < -350 ||
                          (velocity < 350 && _pull.value >= .32)) {
                        _open();
                      } else {
                        _pull.animateBack(0, curve: Curves.easeOutQuart);
                      }
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.chevron_left,
                          color: Colors.white70,
                          size: 18,
                        ),
                        NetworkImgLayer(
                          src: widget.items.first.cover,
                          width: previewWidth,
                          height: previewHeight,
                        ),
                      ],
                    ),
                  ),
                ),
                builder: (_, child) {
                  if (!widget.controlsVisible && _pull.isDismissed) {
                    return const SizedBox.shrink();
                  }
                  return Stack(
                    children: [
                      Positioned(
                        bottom: math.max(84.0, height * .205),
                        right: peek - previewWidth + travel * _pull.value,
                        child: child!,
                      ),
                    ],
                  );
                },
              );
            }
            final progress = _slide.value;
            return MouseRegion(
              cursor: SystemMouseCursors.basic,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _close,
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: bottom + cardHeight + 4,
                    child: Opacity(
                      opacity: progress,
                      child: IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .closeButtonTooltip,
                        color: Colors.white,
                        icon: const Icon(Icons.keyboard_double_arrow_right),
                        onPressed: _close,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: bottom,
                    child: FractionalTranslation(
                      translation: Offset(1 - progress, 0),
                      child: list,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _RelatedCard extends StatelessWidget {
  const _RelatedCard({required this.item, required this.height});
  final HotVideoItemModel item;
  final double height;

  @override
  Widget build(BuildContext context) {
    final width = height * 1.6;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Stack(
        children: [
          NetworkImgLayer(
            src: item.cover,
            width: width,
            height: height,
            borderRadius: BorderRadius.zero,
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black87, Colors.transparent, Colors.black87],
                  stops: [0, .6, 1],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.25,
                        ),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        spacing: 8,
                        children: [
                          StatWidget(
                            type: .play,
                            value: item.stat.view,
                            color: Colors.white,
                          ),
                          StatWidget(
                            type: .danmaku,
                            value: item.stat.danmu,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
