import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/progress_bar/audio_video_progress_bar.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/player/presentation/progress_chart.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/feed_back.dart';

abstract interface class ProgressMarkers {
  bool get isFileSource;
  List<Segment> get segmentProgressList;
  List<ViewPointSegment> get viewPointList;
  ReadonlySignal<bool> get showVP;
  ReadonlySignal<bool> get showDmTrendChart;
  ReadonlySignal<LoadingState<List<double>>?> get dmTrend;
}

/// The compact indicator is read-only except for unlocked mobile chapters.
/// Only the expanded track owns seek gestures and the desktop hover preview.
class PlaybackTrack extends StatelessWidget {
  const PlaybackTrack({
    super.key,
    required this.controller,
    required this.markers,
    required this.primary,
    required this.isPipMode,
    this.controls,
  });

  final PlPlayerController controller;
  final ProgressMarkers markers;
  final Color primary;
  final bool isPipMode;
  final AnimationController? controls;

  void onDragStart(ThumbDragDetails duration) {
    feedBack();
    controller
      ..danmakuClock.preview(duration.timeStamp)
      ..onDesktopProgressDragStart(duration.timeStamp)
      ..onSeekStart(duration.seconds);
  }

  void onDragUpdate(ThumbDragDetails duration) {
    controller
      ..danmakuClock.preview(duration.timeStamp)
      ..updateProgressPreview(duration.timeStamp)
      ..seekPosition.value = duration.seconds;
  }

  void onSeek(int milliseconds) {
    controller
      ..position.value = milliseconds ~/ 1000
      ..seekTo(Duration(milliseconds: milliseconds))
      ..onSeekEnd();
  }

  void _onHoverStart(ThumbDragDetails details) {
    if (controls?.isForwardOrCompleted != true) return;
    controller.onDesktopProgressHoverStart(details.timeStamp);
  }

  void _onHoverUpdate(ThumbDragDetails details) {
    if (controls?.isForwardOrCompleted != true) return;
    controller.onDesktopProgressHoverUpdate(details.timeStamp);
  }

  void _seekChapter(Duration position) {
    if (!controller.controlsLock.value) controller.seekTo(position);
  }

  @override
  Widget build(BuildContext context) {
    final compact = controls == null;
    final desktop = !compact && PlatformUtils.isDesktop;
    final bottom = compact
        ? 0.75
        : (desktop ? desktopProgressHoverPadding : 5.25);
    final bar = SignalBuilder(
      builder: (_) => ProgressBar(
        progress: controller.progress,
        buffered: controller.buffered.value,
        total: controller.duration.value,
        progressBarColor: primary,
        baseBarColor: const Color(0x33FFFFFF),
        bufferedBarColor: primary.withValues(alpha: 0.4),
        thumbColor: primary,
        thumbGlowColor: primary.withAlpha(80),
        barHeight: desktopProgressBarHeight,
        thumbRadius: compact ? 2.5 : desktopProgressThumbRadius,
        thumbGlowRadius: compact ? 30 : 25,
        minHeight: desktop ? desktopProgressInteractiveHeight : null,
        onDragStart: compact ? null : onDragStart,
        onDragCancel: compact ? null : controller.onSeekEnd,
        onDragUpdate: compact ? null : onDragUpdate,
        onSeek: compact ? null : onSeek,
        onHoverStart: desktop ? _onHoverStart : null,
        onHoverUpdate: desktop ? _onHoverUpdate : null,
        onHoverEnd: desktop ? controller.onDesktopProgressHoverEnd : null,
      ),
    );
    return SignalBuilder(
      builder: (_) {
        final chapters =
            !isPipMode &&
            controller.showViewPoints &&
            markers.viewPointList.isNotEmpty;
        final labels = chapters && markers.showVP.value;
        final trend =
            !isPipMode &&
                (!compact || controller.showDmChart) &&
                markers.showDmTrendChart.value
            ? markers.dmTrend.value?.dataOrNull
            : null;
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            bar,
            if (controller.blockConfig.enableBlock &&
                markers.segmentProgressList.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: bottom,
                child: SegmentProgressBar(
                  segments: markers.segmentProgressList,
                ),
              ),
            if (chapters && !labels)
              Positioned(
                left: 0,
                right: 0,
                bottom: bottom,
                child: SignalBuilder(
                  builder: (_) {
                    final total = controller.duration.value;
                    return ViewPointDividerBar(
                      segments: markers.viewPointList,
                      progress: total > 0
                          ? controller.position.value / total
                          : 0.0,
                    );
                  },
                ),
              ),
            if (labels)
              if (desktop)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: desktopProgressBarTopInset,
                  child: ViewPointSegmentProgressBar(
                    segments: markers.viewPointList,
                    onSeek: controller.seekTo,
                  ),
                )
              else
                Padding(
                  padding: EdgeInsets.only(bottom: compact ? 4.25 : 8.75),
                  child: ViewPointSegmentProgressBar(
                    segments: markers.viewPointList,
                    onSeek: compact && PlatformUtils.isMobile
                        ? _seekChapter
                        : null,
                  ),
                ),
            if (trend != null)
              ProgressChart(
                color: primary,
                trend: trend,
                hasChapters: labels,
                offset: compact
                    ? 0
                    : (desktop ? desktopProgressDmChartOffset : 4.5),
                fixedLayoutHeight: desktop,
              ),
            if (desktop)
              Positioned.fill(
                child: IgnorePointer(
                  child: SignalBuilder(
                    builder: (_) => CustomPaint(
                      painter: _DesktopProgressHoverPainter(
                        hoverValue: controller.showDesktopProgressFeedback.value
                            ? controller.desktopProgressHoverValue.value
                            : null,
                        color: primary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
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
