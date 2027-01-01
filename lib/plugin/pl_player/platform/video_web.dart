import 'dart:async' show StreamSubscription;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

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
    final subscription = player.stream.size.listen((size) {
      rect.value = Rect.fromLTWH(0, 0, size.$1.toDouble(), size.$2.toDouble());
    });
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
  late Subtitle _subtitle = widget.controller.player.state.subtitle;
  late EdgeInsets _padding = widget.configuration.padding;
  StreamSubscription<Subtitle>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = widget.controller.player.stream.subtitle.listen((value) {
      if (mounted) setState(() => _subtitle = value);
    });
  }

  @override
  void didUpdateWidget(SubtitleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.configuration.padding != widget.configuration.padding) {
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
    if (!configuration.visible) return const SizedBox.shrink();
    final secondaryStyle = configuration.secondaryStyle ?? configuration.style;
    final content = _subtitle.first.isEmpty
        ? _line(
            _subtitle.second,
            secondaryStyle,
            configuration.secondaryStyle == null
                ? configuration.secondaryStrokeStyle ??
                      configuration.strokeStyle
                : configuration.secondaryStrokeStyle,
          )
        : _subtitle.second.isEmpty
        ? _line(_subtitle.first, configuration.style, configuration.strokeStyle)
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _line(
                _subtitle.first,
                configuration.style,
                configuration.strokeStyle,
              ),
              SizedBox(height: configuration.spacing),
              _line(
                _subtitle.second,
                secondaryStyle,
                configuration.secondaryStyle == null
                    ? configuration.secondaryStrokeStyle ??
                          configuration.strokeStyle
                    : configuration.secondaryStrokeStyle,
              ),
            ],
          );
    return AnimatedContainer(
      curve: AppMotion.out,
      margin: _padding,
      duration: AppMotion.duration(context, AppMotion.instant),
      alignment: Alignment.bottomCenter,
      child: widget.enableDragSubtitle
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (details) => setState(() {
                _padding = _padding.copyWith(
                  bottom: (_padding.bottom - details.delta.dy).clamp(
                    0.0,
                    200.0,
                  ),
                );
              }),
              onVerticalDragEnd: (_) => widget.onUpdatePadding?.call(_padding),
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
