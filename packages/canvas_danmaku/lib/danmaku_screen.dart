import 'dart:math';

import 'package:canvas_danmaku/danmaku_controller.dart';
import 'package:canvas_danmaku/layout.dart';
import 'package:canvas_danmaku/models/danmaku_content_item.dart';
import 'package:canvas_danmaku/models/danmaku_item.dart';
import 'package:canvas_danmaku/models/danmaku_option.dart';
import 'package:canvas_danmaku/playback.dart';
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
  DanmakuPaths? _paths;
  double? _mediaRate;
  int _lastElapsed = 0;
  int _anchorTick = 0;
  int _anchorMs = 0;

  // Playback options are expressed in wall seconds by the player. A timed
  // canvas uses media milliseconds for every painter, including special cues.
  double get _scrollTiming => _mediaRate == null
      ? _scrollVelocityOrDuration
      : _option.scrollFixedVelocity
      ? _scrollVelocityOrDuration / _mediaRate!
      : _scrollVelocityOrDuration * _mediaRate!;

  double get _staticTiming =>
      _option.staticDurationInMilliseconds * (_mediaRate ?? 1);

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

    _danmakuHeight = _measureTrackHeight();

    _ticker = createTicker(_tick);
    _notifier = ValueNotifier(0);

    _init(widget.size);
    widget.createdController(
      DanmakuController<T>(
        addDanmaku: _addDanmaku,
        present: _present,
        setMask: _setMask,
        updateOption: _updateOption,
        pause: _pause,
        resume: _resume,
        clear: _clear,
        getOption: () => _option,
        needsLayout: () => _paths == null,
        isRunning: () => _running,
        findDanmaku: findDanmaku,
        findSingleDanmaku: findSingleDanmaku,
        getTrackCount: () => _trackCount,
        scrollDanmaku: _scrollDanmakuItems,
        staticDanmaku: _staticDanmakuItems.value,
        specialDanmaku: _specialDanmakuItems,
      ),
    );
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

  void _startTicker() {
    _lastElapsed = _anchorTick = 0;
    _anchorMs = _notifier.value;
    _ticker.start();
  }

  int _time = 0;
  int? _nextStaticExpiry;
  void _tick(Duration elapsed) {
    _lastElapsed = elapsed.inMilliseconds;
    final rate = _mediaRate;
    _notifier.value = rate == null
        ? _lastElapsed + _lastTick
        : _anchorMs + (min(350, _lastElapsed - _anchorTick) * rate).round();
    if (_time++ > 10 ||
        (_nextStaticExpiry != null && _notifier.value >= _nextStaticExpiry!)) {
      _time = 0;
      _lazyTick(_notifier.value);
    }
  }

  double _measureTrackHeight() {
    final text = TextPainter(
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
    final height = text.height;
    text.dispose();
    return height;
  }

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

  double? _imageHeight(DanmakuContentItem<T> content) => content.images.isEmpty
      ? null
      : max(
          1.0,
          min(_danmakuHeight * content.rows, _viewHeight) - _option.strokeWidth,
        );

  bool _handleNormalDanmaku(
    DanmakuContentItem<T> content,
    bool Function(int, double) canAdd, {
    bool scroll = false,
  }) {
    bool added = false;

    if (_trackCount == 0) return false;
    final layout = DanmakuLayout<T>(content, _option, _imageHeight(content));
    final danmakuWidth = layout.width;
    if (!scroll &&
        content.type != DanmakuItemType.scroll &&
        _option.static2Scroll &&
        danmakuWidth > _viewWidth) {
      layout.dispose();
      return false;
    }

    DanmakuItem<T> getItem() => layout.create(_viewWidth, _repaintPrefix);

    for (var i = 0; i < _trackCount; i++) {
      final index = content.type == DanmakuItemType.bottom
          ? _trackCount - 1 - i
          : i;

      if (added = canAdd(index, danmakuWidth)) {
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
        _startTicker();
      }
    } else {
      if (_trackCount > 0 && content.selfSend) {
        _scrollDanmakuItems[0].add(getItem());
        added = true;
      } else if (_trackCount > 0 &&
          (content.type == DanmakuItemType.scroll || scroll) &&
          _option.massiveMode) {
        _scrollDanmakuItems[_random.nextInt(_trackCount)].add(getItem());
        added = true;
      }
    }

    layout.dispose();
    return added;
  }

  /// Move straight to the requested media time. Reuse only still-active images
  /// from this same canvas and publish the three layers together.
  void _present(DanmakuBatch<T> batch) {
    if (!mounted ||
        _trackCount == 0 ||
        _viewWidth <= 0 ||
        batch.positionMs < 0 ||
        !batch.rate.isFinite ||
        batch.rate <= 0) {
      return;
    }
    if (_mediaRate != batch.rate) _paths = null;
    _mediaRate = batch.rate;
    final paths = _paths ??= DanmakuPaths(
      screen: _viewWidth,
      tracks: _trackCount,
      options: _option,
      rate: batch.rate,
    );
    final target = batch.positionMs;
    _anchorMs = target;
    _anchorTick = _lastElapsed;
    final previous = batch.replace ? _takeVisible() : null;
    if (batch.replace) {
      paths.rewind();
      _nextStaticExpiry = null;
    } else {
      _lazyTick(target);
    }
    var changed = batch.replace;
    var fixedChanged = batch.replace;
    try {
      for (final cue in batch.cues) {
        final age = target - cue.startMs;
        final content = cue.content;
        if (age < 0 || _option.hideWhat(content.type)) continue;
        DanmakuItem<T>? reuse() {
          final old = previous?.remove(cue.key);
          if (old == null) return null;
          if (!identical(old.content, content)) {
            old.dispose();
            return null;
          }
          return old
            ..suspend = false
            ..expired = false
            ..staticTrack = null
            ..staticLaneFraction = null;
        }

        if (content is SpecialDanmakuContentItem<T>) {
          if (age >= content.duration) continue;
          final item =
              reuse() ??
              DanmakuItem<T>(
                onNeedsPaint: _repaintPrefix,
                width: 0,
                height: 0,
                content: content,
              );
          _specialDanmakuItems.add(
            item
              ..cueKey = cue.key
              ..drawTick = cue.startMs,
          );
          changed = true;
          continue;
        }
        final layout = DanmakuLayout<T>(
          content,
          _option,
          _imageHeight(content),
        );
        try {
          final slot = paths.place(cue, layout.measure);
          if (slot == null) continue;
          final width = slot.size.width;
          final x = slot.scrolling
              ? paths.xAt(width, age)
              : (_viewWidth - width) / 2;
          if (slot.scrolling ? x <= -width : age >= paths.staticMs) continue;
          final left = slot.scrolling && content.reverse
              ? _viewWidth - width - x
              : x;
          final item = (reuse() ?? layout.create(left, _repaintPrefix))
            ..cueKey = cue.key
            ..startMs = cue.startMs
            ..xPosition = left
            ..drawTick = slot.scrolling ? target : cue.startMs;
          if (slot.scrolling) {
            _scrollDanmakuItems[slot.track].add(item);
          } else {
            final fixed = _staticDanmakuItems.value;
            fixed[slot.track]?.dispose();
            fixed[slot.track] = item;
            _expiresAt(cue.startMs + paths.staticMs.ceil());
            fixedChanged = true;
          }
          changed = true;
        } finally {
          layout.dispose();
        }
      }
    } finally {
      if (previous != null) {
        for (final item in previous.values) {
          item.dispose();
        }
      }
    }
    if (changed) _layoutRevision++;
    if (batch.replace && _isEmpty && _ticker.isActive) _ticker.stop();
    if (target != _notifier.value) {
      _notifier.value = target;
    } else if (changed) {
      _notifier.refresh();
    }
    if (fixedChanged) _staticDanmakuItems.refresh();
    if (_running && !_isEmpty && !_ticker.isActive) _startTicker();
  }

  Map<Object, DanmakuItem<T>> _takeVisible() {
    final active = <Object, DanmakuItem<T>>{};
    void take(DanmakuItem<T> item) {
      final key = item.cueKey;
      if (key == null || item.expired) {
        item.dispose();
      } else {
        active[key]?.dispose();
        active[key] = item;
      }
    }

    for (final lane in _scrollDanmakuItems) {
      for (final item in lane) {
        take(item);
      }
      lane.clear();
    }
    final fixed = _staticDanmakuItems.value;
    for (var i = 0; i < fixed.length; i++) {
      if (fixed[i] case final item?) take(item);
      fixed[i] = null;
    }
    for (final item in _specialDanmakuItems) {
      take(item);
    }
    _specialDanmakuItems.clear();
    return active;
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
          _startTicker();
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
      _startTicker();
    }
    _staticDanmakuItems.refresh();
  }

  /// 清空弹幕
  void _clear() {
    if (!mounted) return;
    _paths = null;
    _clearDanmakus();
    _notifier.refresh();
  }

  /// 更新弹幕设置
  void _updateOption(DanmakuOption option) {
    _paths = null;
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
      _danmakuHeight = _measureTrackHeight();
    }
    if (fontMetricsChanged ||
        clearParagraph ||
        areaChanged ||
        safeAreaChanged) {
      _reflow(_viewWidth, remeasure: clearParagraph);
    }

    if (needRestart) {
      _startTicker();
    } else {
      _notifier.refresh();
      _staticDanmakuItems.refresh();
    }
  }

  void _clearDanmakus() {
    _nextStaticExpiry = null;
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
    final item = _scrollDanmakuItems[index].lastOrNull;
    if (item == null) return true;
    return canFollow(
      screen: _viewWidth,
      previousX: item.xPosition,
      previousWidth: item.width,
      width: newDanmakuWidth,
      fixedVelocity: _option.scrollFixedVelocity,
    );
  }

  /// 确定静态弹幕是否可以添加
  bool _staticCanAddToTrack(int index, double _) {
    final items = _staticDanmakuItems.value;
    if (items[index] != null) return false;
    for (var i = _trackCount; i < items.length; i++) {
      if (items[i]?.staticTrack == index) return false;
    }
    return true;
  }

  void _expiresAt(int tick) {
    if (_nextStaticExpiry == null || tick < _nextStaticExpiry!) {
      _nextStaticExpiry = tick;
    }
  }

  bool _hasLeft(DanmakuItem<T> item, int tick) {
    if (item.expired) return true;
    if (item.suspend) return false;
    final start = item.startMs ?? item.drawTick;
    if (start == null) return false;
    final span = _option.durationInMilliseconds * (_mediaRate ?? 1);
    return tick - start >=
        (_option.scrollFixedVelocity && _viewWidth > 0
            ? span * (1 + item.width / _viewWidth)
            : span);
  }

  @pragma("vm:prefer-inline")
  void _lazyTick(int tick) {
    // 移除屏幕外滚动弹幕
    for (var i in _scrollDanmakuItems) {
      i.removeWhereUnsafe((item) => item.needRemove(_hasLeft(item, tick)));
    }
    _nextStaticExpiry = null;
    _staticDanmakuItems.removeWhere((item) {
      if (item.suspend || item.drawTick == null) return false;
      final expiry = item.drawTick! + _staticTiming.ceil();
      if (_mediaRate != null && expiry > tick) _expiresAt(expiry);
      return item.needRemove(tick >= expiry);
    });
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
    _paths = null;
    if (_viewWidth <= 0 || _viewHeight <= 0) return;
    var newCount = (_viewHeight * _option.area) ~/ _danmakuHeight;
    if (_option.safeArea && _option.area == 1) newCount--;
    newCount = max(1, newCount);

    final oldCount = _trackCount;
    void updateImageHeight(DanmakuItem<T> item) {
      if (item.content.images.isEmpty) return;
      final height = _imageHeight(item.content);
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
      var lane = preferred;
      if (rightEdges[lane] > item.xPosition) {
        for (var other = 0; other < newCount; other++) {
          final overlap = max(0.0, rightEdges[other] - item.xPosition);
          final bestOverlap = max(0.0, rightEdges[lane] - item.xPosition);
          if (overlap < bestOverlap ||
              (overlap == bestOverlap &&
                  (other - preferred).abs() < (lane - preferred).abs())) {
            lane = other;
          }
        }
      }
      _scrollDanmakuItems[lane].add(item);
      rightEdges[lane] = max(rightEdges[lane], item.xPosition + item.width);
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
      var lane = preferred;
      if (occupancy[lane] != 0) {
        for (var other = 0; other < newCount; other++) {
          if (occupancy[other] < occupancy[lane] ||
              (occupancy[other] == occupancy[lane] &&
                  (other - preferred).abs() < (lane - preferred).abs())) {
            lane = other;
          }
        }
      }
      if (occupancy[lane]++ == 0) {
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
                      durationInMilliseconds: _scrollTiming,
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
                      staticDurationInMilliseconds: _staticTiming,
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
                      layoutRevision: _layoutRevision,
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
    // A tall sticker on the last lane extends upwards into its neighbour.
    final start = min(dy ~/ _danmakuHeight + 1, _trackCount - 1);
    double top(int track, DanmakuItem<T> item) =>
        item.paintTop(track * _danmakuHeight, _viewHeight);

    bool hit(int track, DanmakuItem<T> item) =>
        item.xPosition <= dx &&
        dx <= item.xPosition + item.width &&
        dy >= top(track, item) &&
        dy - top(track, item) < max(item.height, _danmakuHeight);

    // 静态层叠在滚动层之上；同层内轨道号大的后绘制，优先命中
    for (var j = start; j >= 0; j--) {
      final statics = _staticDanmakuItems.value;
      for (var i = statics.length - 1; i >= _trackCount; i--) {
        final item = statics[i];
        if (item != null && item.staticTrack == j && hit(j, item)) {
          yield (top(j, item), item);
        }
      }
      final item = statics[j];
      if (item != null && hit(j, item)) {
        yield (top(j, item), item);
      }
    }

    for (var j = start; j >= 0; j--) {
      for (var i in _scrollDanmakuItems[j].reversed) {
        if (hit(j, i)) {
          yield (top(j, i), i);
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
