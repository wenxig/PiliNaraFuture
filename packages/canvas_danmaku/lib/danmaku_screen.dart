import 'dart:math';

import 'package:canvas_danmaku/danmaku_controller.dart';
import 'package:canvas_danmaku/models/danmaku_content_item.dart';
import 'package:canvas_danmaku/models/danmaku_item.dart';
import 'package:canvas_danmaku/models/danmaku_option.dart';
import 'package:canvas_danmaku/scroll_danmaku_painter.dart';
import 'package:canvas_danmaku/special_danmaku_painter.dart';
import 'package:canvas_danmaku/static_danmaku_painter.dart';
import 'package:canvas_danmaku/utils/utils.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

class DanmakuScreen<T> extends StatefulWidget {
  // 创建Screen后返回控制器
  final ValueChanged<DanmakuController<T>> createdController;
  final DanmakuOption option;
  final Size size;

  const DanmakuScreen({
    super.key,
    required this.createdController,
    required this.option,
    required this.size,
  });

  @override
  State<DanmakuScreen<T>> createState() => _DanmakuScreenState<T>();
}

class _DanmakuScreenState<T> extends State<DanmakuScreen<T>>
    with SingleTickerProviderStateMixin {
  /// 视图宽度
  double _viewWidth = 0;
  double _viewHeight = 0;
  double devicePixelRatio = 1;

  final _prefixRepaint = ValueNotifier(0);

  void _repaintPrefix() => _prefixRepaint.value++;

  /// 弹幕配置
  late DanmakuOption _option;

  /// 滚动弹幕
  final _scrollDanmakuItems = <List<DanmakuItem<T>>>[];

  /// 静态弹幕
  final _staticDanmakuItems = ListValueNotifier(<DanmakuItem<T>?>[]);

  /// 高级弹幕
  final _specialDanmakuItems = <DanmakuItem<T>>[];

  /// 遮挡区，画布坐标系；见 DanmakuController.setMask
  final _mask = ValueNotifier<Path?>(null);

  void _setMask(Path? mask) {
    if (!mounted) return;
    _mask.value = mask;
  }

  bool get _isEmpty =>
      _scrollDanmakuItems.every((list) => list.isEmpty) &&
      _staticDanmakuItems.value.nonNulls.isEmpty &&
      _specialDanmakuItems.isEmpty;

  /// 弹幕高度
  double _danmakuHeight = 0;

  /// 弹幕轨道数
  int _trackCount = 0;
  int _layoutRevision = 0;

  /// 滚动弹幕速度或时间，负号表示速度
  double _scrollVelocityOrDuration = 0;

  late final _random = Random();

  late final Ticker _ticker;
  late final ValueNotifier<int> _notifier;
  late int _lastTick = 0;

  /// 运行状态
  bool _running = true;

  @override
  void initState() {
    super.initState();
    _option = widget.option;
    if (!_option.scrollFixedVelocity) {
      _scrollVelocityOrDuration = _option.durationInMilliseconds;
    }
    DmUtils.updateSelfSendPaint(_option.strokeWidth);

    _danmakuHeight = _textPainter.height;

    _ticker = createTicker(_tick);
    _notifier = ValueNotifier(0);

    widget.createdController(
      DanmakuController<T>(
        addDanmaku: _addDanmaku,
        setMask: _setMask,
        updateOption: _updateOption,
        pause: _pause,
        resume: _resume,
        clear: _clear,
        getOption: () => _option,
        isRunning: () => _running,
        findDanmaku: findDanmaku,
        findSingleDanmaku: findSingleDanmaku,
        getTrackCount: () => _trackCount,
        scrollDanmaku: _scrollDanmakuItems,
        staticDanmaku: _staticDanmakuItems.value,
        specialDanmaku: _specialDanmakuItems,
      ),
    );

    _init(widget.size);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    DmUtils.devicePixelRatio = devicePixelRatio;
    if (devicePixelRatio > this.devicePixelRatio) {
      for (var i in _scrollDanmakuItems) {
        for (var e in i) {
          e.clearImage();
        }
      }
      for (var e in _staticDanmakuItems.value) {
        e?.clearImage();
      }
      for (var item in _specialDanmakuItems) {
        item.clearImage();
      }
      this.devicePixelRatio = devicePixelRatio;
    }
  }

  int _time = 0;
  void _tick(Duration elapsed) {
    _notifier.value = elapsed.inMilliseconds + _lastTick;
    if (_time++ > 10) {
      _time = 0;
      _lazyTick(_notifier.value);
    }
  }

  TextPainter get _textPainter => TextPainter(
    text: TextSpan(
      text: '弹幕',
      style: TextStyle(
        fontSize: _option.fontSize,
        fontFamily: _option.fontFamily,
        height: _option.lineHeight,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void dispose() {
    _running = false;
    _ticker.dispose();
    _clearDanmakus();
    _notifier.dispose();
    _staticDanmakuItems.dispose();
    _mask.dispose();
    _prefixRepaint.dispose();
    super.dispose();
  }

  double? _imageHeight(DanmakuContentItem content) => content.images.isEmpty
      ? null
      : max(
          1.0,
          _danmakuHeight * min(content.rows, _trackCount) - _option.strokeWidth,
        );

  bool _handleNormalDanmaku(
    DanmakuContentItem<T> content,
    bool Function(int, double) canAdd, {
    bool scroll = false,
  }) {
    bool added = false;

    final fontSize = content.scaledSize(
      _option.fontSize,
      _option.smallFontScale,
    );
    final rows = min(content.rows, _trackCount);
    if (rows == 0) return false;
    final imageHeight = _imageHeight(content);
    final paragraph = DmUtils.generateParagraph(
      imageHeight: imageHeight,
      content: content,
      fontSize: fontSize,
      fontWeight: _option.fontWeight,
      fontFamily: _option.fontFamily,
    );

    final danmakuWidth =
        (content.selfSend
            ? paragraph.maxIntrinsicWidth + 4
            : paragraph.maxIntrinsicWidth) +
        _option.strokeWidth;
    final danmakuHeight = paragraph.height + _option.strokeWidth;

    if (!scroll &&
        content.type != DanmakuItemType.scroll &&
        _option.static2Scroll &&
        danmakuWidth > _viewWidth) {
      paragraph.dispose();
      return false;
    }

    DanmakuItem<T> getItem() => DanmakuItem<T>(
      onNeedsPaint: _repaintPrefix,
      imageHeight: imageHeight,
      xPosition: _viewWidth,
      width: danmakuWidth,
      height: danmakuHeight,
      content: content,
      image: DmUtils.recordDanmakuImage(
        imageHeight: imageHeight,
        contentParagraph: paragraph,
        content: content,
        fontSize: fontSize,
        fontWeight: _option.fontWeight,
        strokeWidth: _option.strokeWidth,
        fontFamily: _option.fontFamily,
      ),
    )..layoutImages(paragraph, _option.strokeWidth);

    final starts = _trackCount - rows + 1;
    for (var i = 0; i < starts; i++) {
      final index = content.type == DanmakuItemType.bottom ? starts - 1 - i : i;

      added = true;
      for (var row = index; row < index + rows; row++) {
        if (!canAdd(row, danmakuWidth)) {
          added = false;
          break;
        }
      }
      if (added) {
        final item = getItem();
        if (content.type == DanmakuItemType.scroll || scroll) {
          _scrollDanmakuItems[index].add(item);
        } else {
          _staticDanmakuItems.value[index] = item;
          if (_running) {
            _staticDanmakuItems.refresh();
          }
        }
        break;
      }
    }

    if (added) {
      if (_running && !_ticker.isActive) {
        _ticker.start();
      }
    } else {
      if (_trackCount > 0 && content.selfSend) {
        _scrollDanmakuItems[0].add(getItem());
        added = true;
      } else if (_trackCount > 0 &&
          (content.type == DanmakuItemType.scroll || scroll) &&
          _option.massiveMode) {
        _scrollDanmakuItems[_random.nextInt(starts)].add(getItem());
        added = true;
      }
    }

    paragraph.dispose();
    return added;
  }

  /// 添加弹幕
  bool _addDanmaku(DanmakuContentItem<T> content) {
    if (!mounted) {
      return false;
    }

    bool added;
    switch (content.type) {
      case DanmakuItemType.scroll:
        if (_option.hideScroll) return false;
        added = _handleNormalDanmaku(content, _scrollCanAddToTrack);
        break;
      case DanmakuItemType.top:
      case DanmakuItemType.bottom:
        if (_option.hideWhat(content.type)) return false;
        added = _handleNormalDanmaku(content, _staticCanAddToTrack);
        if (!added && _option.static2Scroll && !_option.hideScroll) {
          added = _handleNormalDanmaku(
            content,
            _scrollCanAddToTrack,
            scroll: true,
          );
        }
        break;
      case DanmakuItemType.special:
        if (_option.hideSpecial) return false;
        added = true;
        _specialDanmakuItems.add(
          DanmakuItem<T>(
            onNeedsPaint: _repaintPrefix,
            width: 0,
            height: 0,
            content: content,
            image: DmUtils.recordSpecialDanmakuImg(
              content: content as SpecialDanmakuContentItem,
              fontWeight: _option.fontWeight,
              strokeWidth: _option.strokeWidth,
              fontFamily: _option.fontFamily,
            ),
          ),
        );
        if (_running && !_ticker.isActive) {
          _ticker.start();
        }
        break;
    }
    return added;
  }

  /// 暂停
  void _pause() {
    if (!mounted) return;
    _running = false;
    if (_ticker.isActive) {
      _lastTick = _notifier.value;
      _ticker.stop();
    }
  }

  /// 恢复
  void _resume() {
    if (!mounted) return;
    _running = true;
    if (!_isEmpty && !_ticker.isActive) {
      _ticker.start();
    }
    _staticDanmakuItems.refresh();
  }

  /// 清空弹幕
  void _clear() {
    if (!mounted) return;
    _clearDanmakus();
    if (_ticker.isActive) {
      // SchedulerBinding.instance.addPostFrameCallback(
      //   (_) => _ticker.stop(),
      // );
    } else {
      _notifier.refresh();
    }
  }

  /// 更新弹幕设置
  void _updateOption(DanmakuOption option) {
    if (option.durationInMilliseconds != _option.durationInMilliseconds ||
        option.scrollFixedVelocity != _option.scrollFixedVelocity) {
      _scrollVelocityOrDuration = option.scrollFixedVelocity
          ? -_viewWidth / option.durationInMilliseconds
          : option.durationInMilliseconds;
    }

    final fontMetricsChanged =
        option.fontSize != _option.fontSize ||
        option.fontFamily != _option.fontFamily ||
        option.lineHeight != _option.lineHeight;

    final clearScroll = option.hideScroll && !_option.hideScroll;

    final clearParagraph =
        option.smallFontScale != _option.smallFontScale ||
        option.fontSize != _option.fontSize ||
        option.fontWeight != _option.fontWeight ||
        option.strokeWidth != _option.strokeWidth ||
        option.fontFamily != _option.fontFamily;

    final needRestart = _ticker.isActive && clearScroll && clearParagraph;
    if (needRestart) {
      _lastTick = _notifier.value;
      _ticker.stop();
    }

    /// 需要隐藏弹幕时清理已有弹幕
    if (clearScroll) {
      for (var i in _scrollDanmakuItems) {
        for (var e in i) {
          e.dispose();
        }
        i.clear();
      }
    }

    final clearTop = option.hideTop && !_option.hideTop;
    final clearBottom = option.hideBottom && !_option.hideBottom;
    if (clearTop || clearBottom) {
      _staticDanmakuItems.removeWhere(
        (e) => e.needRemove(
          (clearTop && e.content.type == DanmakuItemType.top) ||
              (clearBottom && e.content.type == DanmakuItemType.bottom),
        ),
      );
    }
    if (option.hideSpecial && !_option.hideSpecial) {
      for (var e in _specialDanmakuItems) {
        e.dispose();
      }
      _specialDanmakuItems.clear();
    }

    /// 清理已经存在的 Paragraph 缓存
    if (clearParagraph) {
      DmUtils.updateSelfSendPaint(option.strokeWidth);
      for (var e in _staticDanmakuItems.value) {
        e?.clearImage();
      }
      for (var item in _specialDanmakuItems) {
        item.clearImage();
      }
    }

    final areaChanged = option.area != _option.area;
    final safeAreaChanged = option.safeArea != _option.safeArea;
    _option = option;
    if (fontMetricsChanged) {
      _danmakuHeight = _textPainter.height;
    }
    if (fontMetricsChanged ||
        clearParagraph ||
        areaChanged ||
        safeAreaChanged) {
      _reflow(_viewWidth, remeasure: clearParagraph);
    }

    if (needRestart) {
      _ticker.start();
    } else {
      _notifier.refresh();
      _staticDanmakuItems.refresh();
    }
  }

  void _clearDanmakus() {
    for (var i in _scrollDanmakuItems) {
      for (var e in i) {
        e.dispose();
      }
      i.clear();
    }
    for (int i = 0; i < _staticDanmakuItems.value.length; i++) {
      final item = _staticDanmakuItems[i];
      if (item != null) {
        item.dispose();
        _staticDanmakuItems[i] = null;
      }
    }
    _staticDanmakuItems.refresh();
    for (var e in _specialDanmakuItems) {
      e.dispose();
    }
    _specialDanmakuItems.clear();
  }

  /// 确定滚动弹幕是否可以添加
  bool _scrollCanAddToTrack(int index, double newDanmakuWidth) {
    // A sticker is stored once at its first lane, even when it spans two.
    if (index > 0) {
      for (final above in _scrollDanmakuItems[index - 1].reversed) {
        if (above.content.rows > 1 && !_clears(above, newDanmakuWidth)) {
          return false;
        }
      }
    }
    final item = _scrollDanmakuItems[index].lastOrNull;
    return item == null || _clears(item, newDanmakuWidth);
  }

  bool _clears(DanmakuItem item, double newDanmakuWidth) {
    // 首先保证进入屏幕时不发生重叠
    final right = item.xPosition + item.width;
    if (_viewWidth < right) {
      return false;
    }
    // 其次保证知道移出屏幕前不与速度慢的弹幕(弹幕宽度较小)发生重叠
    if (!_option.scrollFixedVelocity && item.width < newDanmakuWidth) {
      // (1 - ((_viewWidth - item.xPosition) / (item.width + _viewWidth))) > ((_viewWidth) / (_viewWidth + newDanmakuWidth))
      if (right * newDanmakuWidth >
          _viewWidth * (_viewWidth - item.xPosition)) {
        return false;
      }
    }
    return true;
  }

  /// 确定静态弹幕是否可以添加
  bool _staticCanAddToTrack(int index, double _) {
    final items = _staticDanmakuItems.value;
    if (items[index] != null ||
        (index > 0 && items[index - 1]?.content.rows == 2)) {
      return false;
    }
    for (var i = _trackCount; i < items.length; i++) {
      final item = items[i];
      final lane = item?.staticTrack;
      if (item != null &&
          lane != null &&
          lane <= index &&
          index < lane + item.content.rows) {
        return false;
      }
    }
    return true;
  }

  @pragma("vm:prefer-inline")
  void _lazyTick(int tick) {
    // 移除屏幕外滚动弹幕
    for (var i in _scrollDanmakuItems) {
      i.removeWhereUnsafe(
        (item) => item.needRemove(
          item.expired ||
              // `paint()` is skipped when `opacity` is `0`, `expired` is always `false`
              (!item.suspend &&
                  item.drawTick != null &&
                  (tick - item.drawTick!) >= _option.durationInMilliseconds),
        ),
      );
    }
    // 移除静态弹幕
    _staticDanmakuItems.removeWhere(
      (item) => item.needRemove(
        !item.suspend &&
            item.drawTick != null &&
            (tick - item.drawTick!) >= _option.staticDurationInMilliseconds,
      ),
    );
    // 移除高级弹幕
    _specialDanmakuItems.removeWhereUnsafe(
      (item) => item.needRemove(
        item.expired ||
            (item.drawTick != null &&
                (tick - item.drawTick!) >=
                    (item.content as SpecialDanmakuContentItem).duration),
      ),
    );
    // 暂停动画
    if (_isEmpty && _ticker.isActive) {
      _lastTick = tick;
      _ticker.stop();
    }
  }

  // Keep the relative point along each scrolling path and redistribute the
  // same live items to tracks valid for the new viewport. No playback clock,
  // scheduling cursor, hold state or first/last draw timestamp is reset.
  void _reflow(double oldWidth, {bool remeasure = false}) {
    if (_viewWidth <= 0 || _viewHeight <= 0) return;
    var newCount = (_viewHeight * _option.area) ~/ _danmakuHeight;
    if (_option.safeArea && _option.area == 1) newCount--;
    newCount = max(1, newCount);

    final oldCount = _trackCount;
    void updateImageHeight(DanmakuItem item) {
      if (item.content.images.isEmpty) return;
      final height = max(
        1.0,
        _danmakuHeight * min(item.content.rows, newCount) - _option.strokeWidth,
      );
      if (height != item.imageHeight) {
        item
          ..imageHeight = height
          ..clearImage();
      }
    }

    int preferredTrack(int track) =>
        oldCount <= 1 ? 0 : ((track * (newCount - 1)) / (oldCount - 1)).round();

    final scroll = <(int, DanmakuItem<T>)>[];
    for (var track = 0; track < oldCount; track++) {
      for (final item in _scrollDanmakuItems[track]) {
        if (item.needRemove(item.expired)) continue;
        final progress = item.drawTick == null || oldWidth <= 0
            ? 0.0
            : ((oldWidth - item.xPosition) / (oldWidth + item.width)).clamp(
                0.0,
                1.0,
              );
        updateImageHeight(item);
        if (remeasure || item.image == null) {
          item.clearImage();
          item.drawParagraphIfNeeded(
            item.content.scaledSize(_option.fontSize, _option.smallFontScale),
            _option.fontWeight,
            _option.strokeWidth,
            _option.fontFamily,
          );
        }
        item.xPosition = _viewWidth - progress * (_viewWidth + item.width);
        scroll.add((preferredTrack(track), item));
      }
    }

    _scrollDanmakuItems
      ..clear()
      ..changeLength(newCount);
    // In a narrow viewport a few old lanes can converge. Try the nearest
    // compatible lane first; if physically full keep the item in the lane
    // with the least overlap rather than silently dropping it.
    scroll.sort((a, b) => a.$2.xPosition.compareTo(b.$2.xPosition));
    final rightEdges = List.filled(newCount, double.negativeInfinity);
    for (final (preferred, item) in scroll) {
      final span = min(newCount, item.content.rows);
      double edge(int lane) =>
          max(rightEdges[lane], rightEdges[lane + span - 1]);
      var lane = min(preferred, newCount - span);
      if (edge(lane) > item.xPosition) {
        for (var other = 0; other <= newCount - span; other++) {
          final overlap = max(0.0, edge(other) - item.xPosition);
          final bestOverlap = max(0.0, edge(lane) - item.xPosition);
          if (overlap < bestOverlap ||
              (overlap == bestOverlap &&
                  (other - preferred).abs() < (lane - preferred).abs())) {
            lane = other;
          }
        }
      }
      _scrollDanmakuItems[lane].add(item);
      for (var row = lane; row < lane + span; row++) {
        rightEdges[row] = max(rightEdges[row], item.xPosition + item.width);
      }
    }

    final statics = _staticDanmakuItems.value;
    final oldStatics = <(double, DanmakuItem<T>)>[];
    for (var index = 0; index < statics.length; index++) {
      final item = statics[index];
      if (item == null) continue;
      updateImageHeight(item);
      final isBottom = item.content.type == DanmakuItemType.bottom;
      final fraction = item.staticLaneFraction ??= oldCount <= 1
          ? (isBottom ? 1.0 : 0.0)
          : (item.staticTrack ?? index) / (oldCount - 1);
      oldStatics.add((isBottom ? 1 - fraction : fraction, item));
    }
    // Reserve edge lanes for the outermost top/bottom captions first.
    oldStatics.sort((a, b) => a.$1.compareTo(b.$1));
    statics
      ..clear()
      ..length = newCount;
    final occupancy = List.filled(newCount, 0);
    for (final (_, item) in oldStatics) {
      final preferred = (item.staticLaneFraction! * (newCount - 1)).round();
      final span = min(item.content.rows, newCount);
      int load(int lane) => max(occupancy[lane], occupancy[lane + span - 1]);
      var lane = min(preferred, newCount - span);
      if (load(lane) != 0) {
        for (var other = 0; other <= newCount - span; other++) {
          if (load(other) < load(lane) ||
              (load(other) == load(lane) &&
                  (other - preferred).abs() < (lane - preferred).abs())) {
            lane = other;
          }
        }
      }
      for (var row = lane; row < lane + span; row++) {
        occupancy[row]++;
      }
      if (statics[lane] == null) {
        item.staticTrack = null;
        statics[lane] = item;
      } else {
        item.staticTrack = lane;
        statics.add(item);
      }
    }
    _trackCount = newCount;
    _layoutRevision++;
  }

  @override
  void didUpdateWidget(DanmakuScreen<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.size != widget.size) {
      _init(widget.size);
    }
  }

  void _init(Size size) {
    if (!size.isFinite ||
        size.isEmpty ||
        (size.width == _viewWidth && size.height == _viewHeight)) {
      return;
    }
    final oldWidth = _viewWidth;
    _viewWidth = size.width;
    _viewHeight = size.height;
    if (_option.scrollFixedVelocity) {
      _scrollVelocityOrDuration = -_viewWidth / _option.durationInMilliseconds;
    }
    _reflow(oldWidth);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ValueListenableBuilder<Path?>(
        valueListenable: _mask,
        child: Stack(
          children: [
            RepaintBoundary.wrap(
              ValueListenableBuilder(
                valueListenable: _notifier,
                builder: (context, value, child) {
                  return CustomPaint(
                    willChange: _running,
                    painter: ScrollDanmakuPainter(
                      length: _scrollDanmakuItems.fold<int>(
                        0,
                        (p, n) => p + n.length,
                      ),
                      trackHeight: _danmakuHeight,
                      layoutRevision: _layoutRevision,
                      danmakuItems: _scrollDanmakuItems,
                      durationInMilliseconds: _scrollVelocityOrDuration,
                      fontSize: _option.fontSize,
                      smallFontScale: _option.smallFontScale,
                      repaint: _prefixRepaint,
                      fontWeight: _option.fontWeight,
                      strokeWidth: _option.strokeWidth,
                      fontFamily: _option.fontFamily,
                      running: _running,
                      tick: value,
                    ),
                    size: widget.size,
                  );
                },
              ),
              0,
            ),
            RepaintBoundary.wrap(
              ValueListenableBuilder(
                valueListenable: _staticDanmakuItems,
                builder: (context, value, child) {
                  return CustomPaint(
                    painter: StaticDanmakuPainter(
                      count: value.nonNulls.length,
                      trackHeight: _danmakuHeight,
                      layoutRevision: _layoutRevision,
                      danmakuItems: value,
                      staticDurationInMilliseconds:
                          _option.staticDurationInMilliseconds,
                      fontSize: _option.fontSize,
                      smallFontScale: _option.smallFontScale,
                      repaint: _prefixRepaint,
                      fontWeight: _option.fontWeight,
                      strokeWidth: _option.strokeWidth,
                      fontFamily: _option.fontFamily,
                      tick: _notifier.value,
                    ),
                    size: widget.size,
                  );
                },
              ),
              1,
            ),
            RepaintBoundary.wrap(
              ValueListenableBuilder(
                valueListenable: _notifier, // 与滚动弹幕共用控制器
                builder: (context, value, child) {
                  return CustomPaint(
                    willChange: _running,
                    painter: SpecialDanmakuPainter(
                      length: _specialDanmakuItems.length,
                      danmakuItems: _specialDanmakuItems,
                      fontSize: _option.fontSize,
                      repaint: _prefixRepaint,
                      fontWeight: _option.fontWeight,
                      strokeWidth: _option.strokeWidth,
                      fontFamily: _option.fontFamily,
                      running: _running,
                      tick: value,
                    ),
                    size: widget.size,
                  );
                },
              ),
              2,
            ),
          ],
        ),
        // ClipPath 常驻树中，靠 clipBehavior 在 none / antiAlias 间切换，
        // 避免遮挡区在 null ↔ 非 null 间切时重建三层弹幕子树
        builder: (context, mask, child) => ClipPath(
          clipper: mask == null ? null : _MaskClipper(mask, widget.size),
          clipBehavior: mask == null ? Clip.none : Clip.antiAlias,
          child: child,
        ),
      ),
    );
  }

  /// 按绘制顺序由上到下产出命中的弹幕及其所在轨道顶部。
  ///
  /// 纵向可点范围取 max(item.height, 轨道高)：普通弹幕保持整格可点；
  /// 自带字号放大的弹幕会越过本轨向下延伸，因此从点击所在轨道向上回溯。
  Iterable<(double, DanmakuItem<T>)> findDanmaku(Offset position) sync* {
    if (_trackCount == 0 || (_mask.value?.contains(position) ?? false)) {
      return;
    }

    final dx = position.dx;
    final dy = position.dy;
    final start = min(dy ~/ _danmakuHeight, _trackCount - 1);

    bool hit(int track, DanmakuItem<T> item) =>
        item.xPosition <= dx &&
        dx <= item.xPosition + item.width &&
        dy - track * _danmakuHeight < max(item.height, _danmakuHeight);

    // 静态层叠在滚动层之上；同层内轨道号大的后绘制，优先命中
    for (var j = start; j >= 0; j--) {
      final statics = _staticDanmakuItems.value;
      for (var i = statics.length - 1; i >= _trackCount; i--) {
        final item = statics[i];
        if (item != null && item.staticTrack == j && hit(j, item)) {
          yield (j * _danmakuHeight, item);
        }
      }
      final item = statics[j];
      if (item != null && hit(j, item)) {
        yield (j * _danmakuHeight, item);
      }
    }

    for (var j = start; j >= 0; j--) {
      for (var i in _scrollDanmakuItems[j].reversed) {
        if (hit(j, i)) {
          yield (j * _danmakuHeight, i);
        }
      }
    }
  }

  (double, DanmakuItem<T>)? findSingleDanmaku(Offset position) =>
      findDanmaku(position).firstOrNull;
}

typedef ListValueNotifier<T extends Object> = ValueNotifier<List<T?>>;

extension<T extends Object> on ListValueNotifier<T> {
  @pragma("vm:prefer-inline")
  T? operator [](int index) {
    return value[index];
  }

  @pragma("vm:prefer-inline")
  void operator []=(int index, T? item) {
    value[index] = item;
  }

  void removeWhere(bool Function(T element) test) {
    bool remove = false;
    for (int i = 0; i < value.length; i++) {
      final item = value[i];
      if (item != null && test(item)) {
        value[i] = null;
        remove = true;
      }
    }
    if (remove) {
      refresh();
    }
  }
}

extension ValueNotifierExt<T> on ValueNotifier<T> {
  @pragma("vm:prefer-inline")
  void refresh() {
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    notifyListeners();
  }
}

extension<E> on List<E> {
  bool removeWhereUnsafe(bool Function(E) test) {
    int write = 0;
    final length = this.length;
    for (int read = 0; read < length; read++) {
      final element = this[read];
      if (!test(element)) {
        if (write < read) this[write] = element;
        write++;
      }
    }
    if (length != write) {
      this.length = write;
      return true;
    }
    return false;
  }
}

extension<T> on List<List<T>> {
  @pragma("vm:prefer-inline")
  void changeLength(int length) {
    if (length > this.length) {
      addAll(Iterable.generate(length - this.length, (_) => <T>[]));
    } else {
      this.length = length;
    }
  }
}

final class _MaskClipper extends CustomClipper<Path> {
  const _MaskClipper(this.mask, this.canvasSize);

  final Path mask;
  final Size canvasSize;

  @override
  Path getClip(Size size) {
    // 宇宙取 ClipPath 盒子与宿主声明的画布尺寸的并集：
    // 宿主可能把画布声明得比盒子略大（PiliNara 弹幕层盒子高 = 画布高 − 4）
    final universe = Rect.fromLTRB(
      0,
      0,
      max(size.width, canvasSize.width),
      max(size.height, canvasSize.height),
    );
    return Path.combine(
      PathOperation.difference,
      Path()..addRect(universe),
      mask,
    );
  }

  @override
  bool shouldReclip(_MaskClipper oldClipper) =>
      !identical(oldClipper.mask, mask) || oldClipper.canvasSize != canvasSize;
}
