import 'dart:async' show StreamSubscription;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import 'package:pilinarafuture/design/motion/handle_drag.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player_web.dart';

class VideoControllerConfiguration {
  const VideoControllerConfiguration({
    bool? enableHardwareAcceleration,
    bool? androidAttachSurfaceAfterVideoParameters,
    String? hwdec,
  });
}

class VideoController {
  VideoController._(this.player) {
    void resize((int, int) size) {
      rect.value = size.$1 > 0 && size.$2 > 0
          ? Rect.fromLTWH(0, 0, size.$1.toDouble(), size.$2.toDouble())
          : null;
    }

    resize((player.state.width, player.state.height));
    final subscription = player.stream.size.listen(resize);
    player.release.add(() async {
      await subscription.cancel();
      rect.dispose();
      id.dispose();
    });
  }
  final Player player;
  Future<void> get waitUntilFirstFrameRendered => player.firstFrame;
  final rect = ValueNotifier<Rect?>(null);
  final id = ValueNotifier<int?>(null);
  static Future<VideoController> create(
    Player player, {
    VideoControllerConfiguration? configuration,
  }) async => VideoController._(player);
}

class SubtitleViewConfiguration {
  const SubtitleViewConfiguration({
    this.visible = true,
    this.style = const TextStyle(
      color: Colors.white,
      fontSize: 32,
      backgroundColor: Color(0xaa000000),
    ),
    this.strokeStyle,
    this.secondaryStyle,
    this.secondaryStrokeStyle,
    this.spacing = 4,
    this.textAlign = TextAlign.center,
    this.textScaleFactor = 1,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 24),
  });

  final bool visible;
  final TextStyle style;
  final TextStyle? strokeStyle;
  final TextStyle? secondaryStyle;
  final TextStyle? secondaryStrokeStyle;
  final double spacing;
  final TextAlign textAlign;
  final double? textScaleFactor;
  final EdgeInsets padding;
}

class SubtitleView extends StatefulWidget {
  const SubtitleView({
    super.key,
    required this.controller,
    required this.configuration,
    this.enableDragSubtitle = false,
    this.onUpdatePadding,
  });

  final VideoController controller;
  final SubtitleViewConfiguration configuration;
  final bool enableDragSubtitle;
  final ValueChanged<EdgeInsets>? onUpdatePadding;

  @override
  State<SubtitleView> createState() => _SubtitleViewState();
}

class _SubtitleViewState extends State<SubtitleView> {
  late Subtitle _subtitle;
  EdgeInsets? _dragStart;
  late EdgeInsets _padding = widget.configuration.padding;
  StreamSubscription<Subtitle>? _subscription;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    _subscription?.cancel();
    _subscription = null;
    final player = widget.controller.player;
    _subtitle = player.state.subtitle;
    if (!widget.configuration.visible) return;
    _subscription = player.stream.subtitle.listen((value) {
      if (mounted && identical(player, widget.controller.player)) {
        setState(() {
          if (value.isEmpty && _dragStart != null) {
            _padding = _dragStart!;
            _dragStart = null;
          }
          _subtitle = value;
        });
      }
    });
  }

  @override
  void didUpdateWidget(SubtitleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.controller != widget.controller ||
        oldWidget.configuration.visible != widget.configuration.visible;
    if (changed) _listen();
    if (changed ||
        oldWidget.enableDragSubtitle != widget.enableDragSubtitle ||
        oldWidget.configuration.padding != widget.configuration.padding) {
      _dragStart = null;
      _padding = widget.configuration.padding;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Widget _line(String text, TextStyle style, TextStyle? strokeStyle) {
    Widget line(TextStyle textStyle) => Text(
      text,
      textAlign: widget.configuration.textAlign,
      textScaler: TextScaler.linear(widget.configuration.textScaleFactor ?? 1),
      style: textStyle,
    );
    if (strokeStyle == null) return line(style);
    return Stack(
      children: [line(strokeStyle), line(style)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final configuration = widget.configuration;
    if (!configuration.visible || _subtitle.isEmpty) {
      return const SizedBox.shrink();
    }
    final secondaryStyle = configuration.secondaryStyle ?? configuration.style;
    final secondStroke = configuration.secondaryStyle == null
        ? configuration.secondaryStrokeStyle ?? configuration.strokeStyle
        : configuration.secondaryStrokeStyle;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: configuration.spacing,
      children: [
        if (_subtitle.first.isNotEmpty)
          _line(
            _subtitle.first,
            configuration.style,
            configuration.strokeStyle,
          ),
        if (_subtitle.second.isNotEmpty)
          _line(_subtitle.second, secondaryStyle, secondStroke),
      ],
    );
    return AnimatedContainer(
      curve: AppMotion.out,
      margin: _padding,
      duration: _dragStart == null
          ? AppMotion.duration(context, AppMotion.instant)
          : Duration.zero,
      alignment: Alignment.bottomCenter,
      child: widget.enableDragSubtitle
          ? HandleDrag(
              key: ObjectKey(widget.controller),
              axis: Axis.vertical,
              accept: (_) => true,
              trackpad: true,
              onStart: () => _dragStart = _padding,
              onUpdate: (delta) {
                if (_dragStart == null) return;
                setState(() {
                  _padding = _padding.copyWith(
                    bottom: (_padding.bottom - delta).clamp(
                      0.0,
                      200.0,
                    ),
                  );
                });
              },
              onCancel: () {
                final start = _dragStart;
                if (start == null) return;
                setState(() {
                  _dragStart = null;
                  _padding = start;
                });
              },
              onEnd: (_) {
                if (_dragStart == null) return;
                setState(() => _dragStart = null);
                widget.onUpdatePadding?.call(_padding);
              },
              child: content,
            )
          : content,
    );
  }
}

class SimpleVideo extends StatelessWidget {
  const SimpleVideo({
    super.key,
    required this.controller,
    this.fill = Colors.black,
    this.aspectRatio,
  });
  final VideoController controller;
  final Color fill;
  final double? aspectRatio;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller.rect,
    builder: (_, rect, child) {
      final height = rect == null || rect.height == 0 ? 180.0 : rect.height;
      return SizedBox(
        width: height * (aspectRatio ?? rect?.size.aspectRatio ?? 16 / 9),
        height: height,
        child: ColoredBox(color: fill, child: child),
      );
    },
    child: HtmlElementView.fromTagName(
      key: ObjectKey(controller),
      tagName: 'div',
      onElementCreated: (element) {
        (element as web.HTMLDivElement)
          ..style.pointerEvents = 'none'
          ..appendChild(controller.player.video);
      },
    ),
  );
}
