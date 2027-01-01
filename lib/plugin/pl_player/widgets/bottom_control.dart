import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/progress_bar/audio_video_progress_bar.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/features/player/presentation/control_button.dart';
import 'package:pilinarafuture/features/player/presentation/progress_chart.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/widgets/playback_download_speed.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/utils/feed_back.dart';

class BottomControl extends StatelessWidget {
  const BottomControl({
    super.key,
    required this.maxWidth,
    required this.animCtr,
    required this.controller,
    required this.buildBottomControl,
    required this.videoDetailController,
    this.isPipMode = false,
    this.rightControlInset = 34,
  });

  final double maxWidth;
  final double rightControlInset;
  final AnimationController animCtr;
  final PlPlayerController controller;
  final ValueGetter<Widget> buildBottomControl;
  final VideoDetailController videoDetailController;
  final bool isPipMode;

  void onDragStart(ThumbDragDetails duration) {
    feedBack();
    controller
      ..onDesktopProgressDragStart(duration.timeStamp)
      ..onSeekStart(duration.seconds);
  }

  void onDragUpdate(ThumbDragDetails duration) {
    controller.updateDesktopProgressPreviewFromDrag(duration.timeStamp);
    if (!controller.isFileSource && controller.showSeekPreview) {
      controller.updatePreviewIndex(duration.seconds);
    }
    controller.seekPosition.value = duration.seconds;
  }

  void onSeek(int milliseconds) {
    controller
      ..position.value = milliseconds ~/ 1000
      ..onSeekEnd()
      ..seekTo(Duration(milliseconds: milliseconds));
  }

  void _onHoverStart(ThumbDragDetails details) {
    if (!animCtr.isForwardOrCompleted) return;
    controller.onDesktopProgressHoverStart(details.timeStamp);
  }

  void _onHoverUpdate(ThumbDragDetails details) {
    if (!animCtr.isForwardOrCompleted) return;
    controller.onDesktopProgressHoverUpdate(details.timeStamp);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final isDesktop = PlatformUtils.isDesktop;
    final primary = colorScheme.isLight
        ? colorScheme.inversePrimary
        : colorScheme.primary;
    final thumbGlowColor = primary.withAlpha(80);
    final bufferedBarColor = primary.withValues(alpha: 0.4);

    return Padding(
      padding: const .fromLTRB(10, 12, 10, desktopProgressBottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isPipMode && !videoDetailController.isFileSource)
            SignalBuilder(
              builder: (_) {
                if (!controller.usesFullscreenLayout) {
                  return const SizedBox.shrink();
                }
                final layout = controller.fullscreenLayout.value;
                final hasButtons = layout.items(.right).any(layout.showInBar);
                // 外层已有 10 像素边距，网速与最靠内的按钮再间隔 8 像素。
                final right = hasButtons
                    ? rightControlInset +
                          PlayerControlButton.defaultSize +
                          8 -
                          10
                    : 10.0;
                return Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: EdgeInsets.only(right: right, bottom: 4),
                    child: IgnorePointer(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: PlaybackDownloadSpeed(
                          controller: controller,
                          alwaysVisible: true,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              10,
              0,
              10,
              desktopProgressInnerBottomPadding,
            ),
            child: SignalBuilder(
              builder: (_) => IgnorePointer(
                ignoring: !controller.showControls.value,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    SignalBuilder(
                      builder: (_) => ProgressBar(
                        progress: controller.progress,
                        buffered: controller.buffered.value,
                        total: controller.duration.value,
                        progressBarColor: primary,
                        baseBarColor: const Color(0x33FFFFFF),
                        bufferedBarColor: bufferedBarColor,
                        thumbColor: primary,
                        thumbGlowColor: thumbGlowColor,
                        barHeight: desktopProgressBarHeight,
                        thumbRadius: desktopProgressThumbRadius,
                        thumbGlowRadius: 25,
                        minHeight: isDesktop
                            ? desktopProgressInteractiveHeight
                            : null,
                        onDragStart: onDragStart,
                        onDragUpdate: onDragUpdate,
                        onSeek: onSeek,
                        onHoverStart: isDesktop ? _onHoverStart : null,
                        onHoverUpdate: isDesktop ? _onHoverUpdate : null,
                        onHoverEnd: isDesktop
                            ? controller.onDesktopProgressHoverEnd
                            : null,
                      ),
                    ),
                    if (controller.enableBlock &&
                        videoDetailController.segmentProgressList.isNotEmpty)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: isDesktop ? desktopProgressHoverPadding : 5.25,
                        child: SegmentProgressBar(
                          segments: videoDetailController.segmentProgressList,
                        ),
                      ),
                    if (!isPipMode &&
                        controller.showViewPoints &&
                        videoDetailController.viewPointList.isNotEmpty &&
                        !videoDetailController.showVP.value)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: isDesktop ? desktopProgressHoverPadding : 5.25,
                        child: ViewPointDividerBar(
                          segments: videoDetailController.viewPointList,
                          progress: controller.duration.value > 0
                              ? controller.position.value /
                                    controller.duration.value
                              : 0.0,
                        ),
                      ),
                    if (!isPipMode &&
                        controller.showViewPoints &&
                        videoDetailController.viewPointList.isNotEmpty &&
                        videoDetailController.showVP.value)
                      if (isDesktop)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: desktopProgressBarTopInset,
                          child: ViewPointSegmentProgressBar(
                            segments: videoDetailController.viewPointList,
                            onSeek: controller.seekTo,
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.75),
                          child: ViewPointSegmentProgressBar(
                            segments: videoDetailController.viewPointList,
                            onSeek: null,
                          ),
                        ),
                    if (!isPipMode &&
                        videoDetailController.showDmTrendChart.value)
                      if (videoDetailController.dmTrend.value?.dataOrNull
                          case final list?)
                        ProgressChart(
                          color: primary,
                          trend: list,
                          hasChapters:
                              videoDetailController.viewPointList.isNotEmpty &&
                              videoDetailController.showVP.value,
                          offset: isDesktop
                              ? desktopProgressDmChartOffset
                              : 4.5,
                          fixedLayoutHeight: isDesktop,
                        ),
                    if (isDesktop)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: SignalBuilder(
                            builder: (_) {
                              final hoverValue =
                                  controller.showDesktopProgressFeedback.value
                                  ? controller.desktopProgressHoverValue.value
                                  : null;
                              return CustomPaint(
                                painter: _DesktopProgressHoverPainter(
                                  hoverValue: hoverValue,
                                  color: primary,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          buildBottomControl(),
        ],
      ),
    );
  }
}

class _DesktopProgressHoverPainter extends CustomPainter {
  const _DesktopProgressHoverPainter({
    required this.hoverValue,
    required this.color,
  });

  final double? hoverValue;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final value = hoverValue;
    if (value == null) {
      return;
    }

    const capRadius = desktopProgressBarHeight / 2;
    final availableWidth = size.width - desktopProgressBarHeight;
    final centerY = size.height / 2;
    final hoverDx = value * availableWidth + capRadius;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    const triangleHalfWidth = 4.5;
    const triangleHeight = 5.0;
    const gap = 4.0;

    canvas
      ..drawPath(
        Path()
          ..moveTo(
            hoverDx - triangleHalfWidth,
            centerY - gap - triangleHeight,
          )
          ..lineTo(
            hoverDx + triangleHalfWidth,
            centerY - gap - triangleHeight,
          )
          ..lineTo(hoverDx, centerY - gap)
          ..close(),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(
            hoverDx - triangleHalfWidth,
            centerY + gap + triangleHeight,
          )
          ..lineTo(
            hoverDx + triangleHalfWidth,
            centerY + gap + triangleHeight,
          )
          ..lineTo(hoverDx, centerY + gap)
          ..close(),
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant _DesktopProgressHoverPainter oldDelegate) {
    return oldDelegate.hoverValue != hoverValue || oldDelegate.color != color;
  }
}
