import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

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
    with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(vsync: this);
  bool _opening = false;
  bool _dragging = false;
  void _startDrag(DragStartDetails _) {
    _slide.stop();
    _dragging = true;
  }

  void _cancelDrag() {
    if (!_dragging) return;
    _dragging = false;
    _settle(_opening);
  }

  bool get isOpen => _opening || _slide.value > 0;

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _settle(bool open, [double? velocity]) {
    final notify = open && !_opening;
    _opening = open;
    final target = open ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _slide.value = target;
    } else {
      _slide.animateWith(
        SpringSimulation(
          const SpringDescription(mass: 1, stiffness: 900, damping: 60),
          _slide.value,
          target,
          velocity ?? _slide.velocity,
          snapToEnd: true,
        ),
      );
    }
    if (notify) widget.onOpen();
  }

  void _close() => _settle(false);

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
          child: RelatedStrip(
            height: cardHeight,
            items: widget.items,
            onDismiss: () {
              if (_opening) _close();
            },
            onSelect: (item) {
              _close();
              widget.onSelect(item);
            },
          ),
          builder: (context, list) {
            final progress = _slide.value;
            final width = constraints.maxWidth;
            void drag(DragUpdateDetails d) {
              _slide.value -= d.delta.dx / width;
            }

            void release(DragEndDetails d) {
              if (!_dragging) return;
              _dragging = false;
              final speed = -(d.primaryVelocity ?? 0);
              final threshold = _opening ? width * .5 : travel * .32;
              _settle(
                _slide.value * width + speed * .12 >= threshold,
                speed / width,
              );
            }

            final previewBottom = math.max(84.0, height * .205);
            final scale = previewHeight / cardHeight;
            return Listener(
              onPointerCancel: (_) => _cancelDrag(),
              child: Stack(
                children: [
                  if (progress > 0 || _opening) ...[
                    if (_opening || _dragging)
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _close,
                          onHorizontalDragStart: _startDrag,
                          onHorizontalDragUpdate: drag,
                          onHorizontalDragEnd: release,
                          onHorizontalDragCancel: _cancelDrag,
                        ),
                      ),
                    if (_opening)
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
                      key: const ValueKey('relatedStrip'),
                      left: 0,
                      right: 0,
                      bottom: bottom,
                      child: IgnorePointer(
                        ignoring: !_opening,
                        child: Transform.translate(
                          offset: Offset(
                            (width - peek - 8 * scale) * (1 - progress),
                            (bottom - previewBottom) * (1 - progress),
                          ),
                          child: Transform.scale(
                            alignment: Alignment.bottomLeft,
                            scale: scale + (1 - scale) * progress,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                20 * (1 - progress),
                              ),
                              clipBehavior: progress == 1
                                  ? Clip.none
                                  : Clip.antiAlias,
                              child: list,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (!_opening &&
                      (widget.controlsVisible || _dragging || progress > 0))
                    Positioned(
                      key: const ValueKey('relatedPreview'),
                      bottom: previewBottom,
                      right: peek - previewWidth + width * progress,
                      child: Semantics(
                        label: tr('video.tab.related'),
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _settle(true),
                          dragStartBehavior: DragStartBehavior.down,
                          onHorizontalDragStart: _startDrag,
                          onHorizontalDragUpdate: drag,
                          onHorizontalDragCancel: _cancelDrag,
                          onHorizontalDragEnd: release,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.chevron_left,
                                color: Colors.white70,
                                size: 18,
                              ),
                              if (progress == 0)
                                NetworkImgLayer(
                                  src: widget.items.first.cover,
                                  width: previewWidth,
                                  height: previewHeight,
                                )
                              else
                                SizedBox(
                                  width: previewWidth,
                                  height: previewHeight,
                                ),
                            ],
                          ),
                        ),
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

class RelatedStrip extends StatelessWidget {
  const RelatedStrip({
    super.key,
    required this.items,
    required this.height,
    required this.onSelect,
    required this.onDismiss,
    this.detailed = false,
  });
  final List<HotVideoItemModel> items;
  final double height;
  final bool detailed;
  final ValueChanged<HotVideoItemModel> onSelect;
  final VoidCallback onDismiss;

  bool _onScroll(ScrollUpdateNotification event) {
    // 只响应手指继续右拉，避免惯性越界或回弹误关。
    final metrics = event.metrics;
    if (event.depth == 0 &&
        (event.dragDetails?.delta.dx ?? 0) > 0 &&
        metrics.minScrollExtent - metrics.pixels >= 56) {
      onDismiss();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final width = height * 16 / 9;
    return SizedBox(
      height:
          height +
          (detailed ? MediaQuery.textScalerOf(context).scale(66) + 10 : 0),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: _onScroll,
        child: ListView.separated(
          primary: false,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: detailed ? 20 : 8),
          itemCount: items.length,
          separatorBuilder: (_, _) => SizedBox(width: detailed ? 14 : 8),
          itemBuilder: (_, i) {
            final item = items[i];
            return PressTarget(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(item),
              child: !detailed
                  ? _RelatedCard(item: item, height: height)
                  : SizedBox(
                      width: width,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _RelatedCard(
                            item: item,
                            height: height,
                            detailed: true,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.owner.name ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _RelatedCard extends StatelessWidget {
  const _RelatedCard({
    required this.item,
    required this.height,
    this.detailed = false,
  });
  final HotVideoItemModel item;
  final double height;
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final width = height * (detailed ? 16 / 9 : 1.6);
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
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    detailed ? Colors.transparent : Colors.black87,
                    Colors.transparent,
                    Colors.black87,
                  ],
                  stops: const [0, .6, 1],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (detailed)
                      const Spacer()
                    else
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
                          if (detailed && item.duration > 0)
                            Text(
                              DurationUtils.formatDuration(item.duration),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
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
